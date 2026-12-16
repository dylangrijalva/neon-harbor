// A signed-in traveler uses a separate, memory-only session. Guest credentials
// never travel on the sign-in socket, even when returning from an invitation.
function nh_discord_init() {
    discord_guest = undefined;
    discord_stage = "";
    discord_deadline = 0;
    discord_redirect = "";
}

function nh_discord_active() {
    return !is_undefined(discord_guest);
}

function nh_discord_restore_guest() {
    if (!nh_discord_active()) return;
    token = discord_guest.token;
    username = discord_guest.username;
    look = discord_guest.look;
    discord_guest = undefined;
    nh_phone_reset();
}

function nh_discord_exit(_notice = "", _revoked = false) {
    nh_close();
    if (discord_stage == "signout") {
        nh_discord_restore_guest();
        _notice = _revoked ? "Signed out. Guest profile restored." : "Signed out locally. Host confirmation unavailable.";
    }
    discord_stage = "";
    nh_menu("lobby");
    if (_notice != "") nh_toast(_notice);
}

function nh_discord_start() {
    if (nh_discord_active()) {
        nh_menu("discord");
        discord_stage = "signout";
        discord_deadline = clock_s + 5;
        nh_connect();
        return;
    }
    var _host = string_split(server, ":");
    if (_host[1] == "443") {
        discord_redirect = "https://" + _host[0];
    } else if (_host[0] == "127.0.0.1" || _host[0] == "localhost") {
        discord_redirect = "http://" + _host[0];
        if (_host[1] != "80") discord_redirect += ":" + _host[1];
    } else {
        nh_toast("Discord sign-in needs a secure host on port 443.");
        return;
    }
    discord_redirect += "/auth/discord/callback";
    nh_menu("discord");
    discord_stage = "connecting";
    discord_deadline = clock_s + 10;
    nh_connect();
}

function nh_discord_handshake() {
    if (discord_stage == "signout") {
        nh_send({t: "discord_signout", v: 1, token: token});
    } else {
        nh_send({t: "discord_start", v: 1, redirect: discord_redirect});
    }
}

function nh_discord_valid_key(_key) {
    if (!is_string(_key) || string_length(_key) != 64) return false;
    for (var _i = 1; _i <= 64; ++_i) {
        if (string_pos(string_char_at(_key, _i), "0123456789abcdef") == 0) return false;
    }
    return true;
}

// The actor renderer uses these values as sprite indices. A first visit
// has no saved appearance, so keep the look chosen in the guest wardrobe.
function nh_discord_valid_look(_look) {
    if (is_undefined(_look)) return true;
    if (!is_array(_look) || array_length(_look) != 11) return false;
    for (var _i = 0; _i < 11; ++_i) {
        var _slot = _look[_i];
        if (!is_numeric(_slot) || is_bool(_slot) || _slot < 0 || _slot > 5 || floor(_slot) != _slot) return false;
    }
    return true;
}

// Construct the URL locally. The game server can supply only these two
// alphanumeric values, never a browser destination or additional OAuth scopes.
function nh_discord_authorize(_id, _state) {
    if (!is_string(_id) || string_length(_id) < 1 || string_length(_id) > 20 || string_digits(_id) != _id || string_char_at(_id, 1) == "0"
        || !nh_discord_valid_key(_state)) {
        nh_discord_exit("Invalid sign-in request.");
        return;
    }
    var _redirect = string_replace_all(string_replace_all(discord_redirect, ":", "%3A"), "/", "%2F");
    discord_stage = "browser";
    discord_deadline = clock_s + 180;
    url_open("https://discord.com/oauth2/authorize?response_type=code&scope=identify&prompt=consent"
        + "&client_id=" + _id + "&state=" + _state + "&redirect_uri=" + _redirect);
}

function nh_discord_message(_packet) {
    if (clock_s >= discord_deadline) {
        nh_discord_exit("Sign-in timed out. Try again.");
    } else if (!is_struct(_packet) || !variable_struct_exists(_packet, "t") || !is_string(_packet.t)) {
        nh_discord_exit("Invalid sign-in response.");
    } else if (discord_stage == "signout") {
        nh_discord_exit("", _packet.t == "discord_signed_out");
    } else if (_packet.t == "error") {
        var _valid = variable_struct_exists(_packet, "text") && is_string(_packet.text);
        nh_discord_exit(_valid ? string_copy(_packet.text, 1, 80) : "Invalid sign-in response.");
    } else if (discord_stage == "connecting" && _packet.t == "discord_authorize") {
        if (!variable_struct_exists(_packet, "clientId") || !variable_struct_exists(_packet, "state")) {
            nh_discord_exit("Invalid sign-in request.");
            return;
        }
        nh_discord_authorize(_packet.clientId, _packet.state);
    } else if (discord_stage == "browser" && _packet.t == "discord_ready") {
        discord_stage = "code";
        keyboard_string = "";
    } else if (discord_stage == "checking" && _packet.t == "discord_signed_in") {
        var _name = variable_struct_exists(_packet, "name") ? _packet.name : undefined;
        var _look = variable_struct_exists(_packet, "look") ? _packet.look : undefined;
        if (!variable_struct_exists(_packet, "token") || !nh_discord_valid_key(_packet.token)
            || (!is_undefined(_name) && (!is_string(_name) || string_length(_name) > 18))
            || !nh_discord_valid_look(_look)) {
            nh_discord_exit("Invalid session. Sign in again.");
            return;
        }
        nh_save();
        discord_guest = {token: token, username: username, look: array_copy_look(look)};
        token = _packet.token;
        if (is_string(_name) && _name != "") username = _name;
        if (is_array(_look)) look = _look;
        nh_discord_exit("Signed in with Discord.");
    } else {
        nh_discord_exit("This host does not support Discord sign-in.");
    }
}

function nh_discord_controls(_ok, _back) {
    if (_back) {
        nh_discord_exit();
        return;
    }
    if (clock_s >= discord_deadline) {
        nh_discord_exit("Sign-in timed out. Try again.");
        return;
    }
    if (discord_stage != "code") return;
    if (nh_pressed(vk_f2)) keyboard_string = clipboard_get_text();
    keyboard_string = string_copy(string_digits(keyboard_string), 1, 8);
    if (!_ok) return;
    if (string_length(keyboard_string) != 8) {
        nh_toast("Enter the eight digits from your browser.");
        return;
    }
    nh_send({t: "discord_finish", pin: keyboard_string});
    keyboard_string = "";
    discord_stage = "checking";
}

function nh_discord_draw() {
    var _ready = discord_stage == "code";
    nh_card("DISCORD", "Your guest save stays separate on this host.", _ready ? "Sign in" : "Wait");
    nh_stamp(228, 81, HarborStamp.Ticket, 2);
    nh_box(100, 116, 280, 38, #17254c, sea);
    if (_ready) {
        var _digits = keyboard_string + string_repeat("_", 8 - string_length(keyboard_string));
        nh_center(240, 126, _digits, cream, 2);
        nh_center(240, 166, "Enter the code from your browser.", cream);
        nh_center(240, 187, "Never share your code.", yellow);
    } else {
        var _label = "Connecting to host...";
        if (discord_stage == "signout") _label = "Signing out...";
        if (discord_stage == "browser") _label = "Approve in your browser";
        if (discord_stage == "checking") _label = "Checking your code...";
        nh_center(240, 130, _label, cream);
        nh_host_label(166, server);
        nh_center(240, 187, discord_stage == "signout" ? "Restoring your guest pass." : "Only sign in on a host you trust.", yellow);
    }
}
