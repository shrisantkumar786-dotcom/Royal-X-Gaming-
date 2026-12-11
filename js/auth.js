(function () {
  var CFG = window.RX_SUPABASE || { url: '', anonKey: '' };
  var TKEY = 'rx_token', UKEY = 'rx_user', RKEY = 'rx_refresh';

  function base() { return (CFG.url || '').replace(/\/+$/, ''); }
  function configured() { return !!(CFG.url && CFG.anonKey); }
  function token() { return localStorage.getItem(TKEY) || ''; }
  function user() {
    try { return JSON.parse(localStorage.getItem(UKEY) || 'null'); } catch (e) { return null; }
  }
  function save(t, u, r) {
    if (t) localStorage.setItem(TKEY, t);
    if (u) localStorage.setItem(UKEY, JSON.stringify(u));
    if (r) localStorage.setItem(RKEY, r);
  }
  function logout() {
    localStorage.removeItem(TKEY);
    localStorage.removeItem(UKEY);
    localStorage.removeItem(RKEY);
  }

  async function call(path, opts) {
    opts = opts || {};
    var headers = Object.assign({
      'apikey': CFG.anonKey,
      'Content-Type': 'application/json'
    }, opts.headers || {});
    if (token() && !opts.noAuth) headers['Authorization'] = 'Bearer ' + token();

    var res = await fetch(base() + path, {
      method: opts.method || 'GET',
      headers: headers,
      body: opts.body
    });
    var text = await res.text();
    var data = null;
    try { data = text ? JSON.parse(text) : null; } catch (e) { data = text; }
    if (!res.ok) {
      var m = (data && data.error_description) || (data && data.msg) || (data && data.message) || ('Error ' + res.status);
      throw new Error(m);
    }
    return data;
  }

  async function signUp(email, password) {
    return call('/auth/v1/signup', {
      method: 'POST', noAuth: true,
      body: JSON.stringify({ email: email, password: password })
    });
  }

  async function signIn(email, password) {
    var d = await call('/auth/v1/token?grant_type=password', {
      method: 'POST', noAuth: true,
      body: JSON.stringify({ email: email, password: password })
    });
    if (d && d.access_token) save(d.access_token, d.user, d.refresh_token);
    return d;
  }

  async function me() {
    if (!token()) return null;
    try { return await call('/auth/v1/user'); } catch (e) { return null; }
  }

  window.RXAuth = {
    configured: configured, token: token, user: user,
    signUp: signUp, signIn: signIn, me: me, logout: logout
  };
})();
