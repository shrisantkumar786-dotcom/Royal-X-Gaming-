(function () {
  var CFG = window.RX_SUPABASE || { url: '', anonKey: '' };
  var TKEY = 'rx_token', UKEY = 'rx_user', RKEY = 'rx_refresh';

  function isConfigured() { return !!(CFG.url && CFG.anonKey); }
  function token() { return localStorage.getItem(TKEY) || ''; }
  function user() {
    try { return JSON.parse(localStorage.getItem(UKEY) || 'null'); } catch (e) { return null; }
  }
  function saveSession(t, u, r) {
    localStorage.setItem(TKEY, t);
    localStorage.setItem(UKEY, JSON.stringify(u || {}));
    if (r) localStorage.setItem(RKEY, r);
  }

  function refreshToken() { return localStorage.getItem(RKEY) || ''; }

  async function tryRefresh() {
    var rt = refreshToken();
    if (!rt) return false;
    try {
      var res = await fetch(base() + '/auth/v1/token?grant_type=refresh_token', {
        method: 'POST',
        headers: { 'apikey': CFG.anonKey, 'Content-Type': 'application/json' },
        body: JSON.stringify({ refresh_token: rt })
      });
      if (!res.ok) return false;
      var d = await res.json();
      if (d && d.access_token) {
        saveSession(d.access_token, d.user, d.refresh_token);
        return true;
      }
      return false;
    } catch (e) { return false; }
  }
  function logout() {
    localStorage.removeItem(TKEY);
    localStorage.removeItem(UKEY);
    localStorage.removeItem(RKEY);
  }
  function base() { return CFG.url.replace(/\/+$/, ''); }

  async function api(path, opts, isRetry) {
    opts = opts || {};
    var headers = Object.assign({
      'apikey': CFG.anonKey,
      'Content-Type': 'application/json'
    }, opts.headers || {});
    if (token()) headers['Authorization'] = 'Bearer ' + token();
    var res = await fetch(base() + path, {
      method: opts.method || 'GET',
      headers: headers,
      body: opts.body
    });

    // session purana ho gaya ho to bina token ke dobara koshish kariye
    if (res.status === 401 && token() && !isRetry) {
      var ok = await tryRefresh();
      if (ok) return api(path, opts, true);
    }

    var isRead = (opts.method || 'GET') === 'GET' && path.indexOf('/rpc/') === -1;
    if (res.status === 401 && token() && !isRetry && isRead) {
      delete headers['Authorization'];
      var res2 = await fetch(base() + path, {
        method: opts.method || 'GET',
        headers: headers,
        body: opts.body
      });
      if (res2.ok) {
        var txt2 = await res2.text();
        try { return txt2 ? JSON.parse(txt2) : null; } catch (e) { return txt2; }
      }
      logout();
      throw new Error('Login expire ho gaya - dobara login kariye');
    }
    var txt = await res.text();
    var data = null;
    try { data = txt ? JSON.parse(txt) : null; } catch (e) { data = txt; }
    if (!res.ok) {
      throw new Error((data && (data.msg || data.message || data.error_description)) || ('HTTP ' + res.status));
    }
    return data;
  }

  async function sendOtp(email) {
    return api('/auth/v1/otp', { method: 'POST', body: JSON.stringify({ email: email, create_user: true }) });
  }

  async function verifyOtp(email, code) {
    var d = await api('/auth/v1/verify', { method: 'POST', body: JSON.stringify({ email: email, token: code, type: 'email' }) });
    if (d && d.access_token) saveSession(d.access_token, d.user, d.refresh_token);
    return d;
  }

  function signInWithGoogle(redirectTo) {
    var back = redirectTo || (location.origin + location.pathname);
    var url = base() + '/auth/v1/authorize?provider=google&redirect_to=' + encodeURIComponent(back);
    location.href = url;
  }

  async function updatePassword(password) {
    return api('/auth/v1/user', {
      method: 'PUT',
      body: JSON.stringify({ password: password })
    });
  }

  async function recover(email) {
    return api('/auth/v1/recover', {
      method: 'POST',
      body: JSON.stringify({ email: email })
    });
  }

  async function signUp(email, password) {
    return api('/auth/v1/signup', {
      method: 'POST',
      body: JSON.stringify({ email: email, password: password })
    });
  }

  async function signIn(email, password) {
    var d = await api('/auth/v1/token?grant_type=password', {
      method: 'POST',
      body: JSON.stringify({ email: email, password: password })
    });
    if (d && d.access_token) saveSession(d.access_token, d.user, d.refresh_token);
    return d;
  }

  async function anonymousLogin() {
    var d = await api('/auth/v1/signup', { method: 'POST', body: JSON.stringify({ data: {}, gotrue_meta_security: {} }) });
    if (d && d.access_token) saveSession(d.access_token, d.user, d.refresh_token);
    return d;
  }

  async function me() {
    if (!token()) return null;
    try { return await api('/auth/v1/user'); } catch (e) { return null; }
  }

  async function saveProfile(data) {
    var user = await me();
    if (!user || !user.id) throw new Error('login nahi hai');
    var body = Object.assign({ id: user.id }, data);
    return api('/rest/v1/profiles', {
      method: 'POST',
      headers: { 'Prefer': 'resolution=merge-duplicates,return=representation' },
      body: JSON.stringify(body)
    });
  }

  async function balance() {
    var rows = await api('/rest/v1/coin_balance?select=balance');
    return rows && rows.length ? Number(rows[0].balance) : 0;
  }

  async function history() {
    return api('/rest/v1/coin_transactions?select=reason,coins,kind,created_at&order=created_at.desc&limit=40');
  }

  async function adminRegistrations(key, id) {
    return api('/rest/v1/rpc/admin_registrations', {
      method: 'POST',
      body: JSON.stringify({ p_key: key, p_id: id })
    });
  }

  async function adminPrize(key, email, coins, reason) {
    return api('/rest/v1/rpc/admin_prize', {
      method: 'POST',
      body: JSON.stringify({ p_key: key, p_email: email, p_coins: coins, p_reason: reason })
    });
  }

  async function adminSetRoom(key, id, room, pass) {
    return api('/rest/v1/rpc/admin_set_room', {
      method: 'POST',
      body: JSON.stringify({ p_key: key, p_id: id, p_room: room, p_pass: pass })
    });
  }

  async function adminAddTournament(key, t) {
    return api('/rest/v1/rpc/admin_add_tournament', {
      method: 'POST',
      body: JSON.stringify({
        p_key: key, p_title: t.title, p_game: t.game, p_mode: t.mode,
        p_entry: t.entry, p_prize: t.prize, p_slots: t.slots, p_hours: t.hours
      })
    });
  }

  async function tournaments() {
    return api('/rest/v1/tournaments?select=*&order=starts_at.asc&limit=50');
  }

  async function joinTournament(id) {
    return api('/rest/v1/rpc/join_tournament', { method: 'POST', body: JSON.stringify({ p_id: id }) });
  }

  async function myRoom(id) {
    return api('/rest/v1/rpc/my_room', { method: 'POST', body: JSON.stringify({ p_id: id }) });
  }

  async function claimDaily() {
    return api('/rest/v1/rpc/claim_daily', { method: 'POST', body: '{}' });
  }

  async function ownedItems() {
    var rows = await api('/rest/v1/orders?select=item_id,status&limit=100');
    return (rows || []).map(function (r) { return r.item_id; });
  }

  async function topPlayers(limit) {
    return api('/rest/v1/rpc/top_players', { method: 'POST', body: JSON.stringify({ p_limit: limit || 20 }) });
  }

  async function buy(itemId) {
    return api('/rest/v1/rpc/buy_item', { method: 'POST', body: JSON.stringify({ p_item: itemId }) });
  }

  window.RXBackend = {
    isConfigured: isConfigured,
    token: token,
    user: user,
    logout: logout,
    sendOtp: sendOtp,
    signUp: signUp,
    recover: recover,
    updatePassword: updatePassword,
    signInWithGoogle: signInWithGoogle,
    signIn: signIn,
    anonymousLogin: anonymousLogin,
    verifyOtp: verifyOtp,
    me: me,
    saveProfile: saveProfile,
    balance: balance,
    history: history,
    claimDaily: claimDaily,
    tournaments: tournaments,
    adminPrize: adminPrize,
    adminRegistrations: adminRegistrations,
    adminSetRoom: adminSetRoom,
    adminAddTournament: adminAddTournament,
    joinTournament: joinTournament,
    myRoom: myRoom,
    ownedItems: ownedItems,
    topPlayers: topPlayers,
    buy: buy
  };
})();
