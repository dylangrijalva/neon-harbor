nh_voice_stop();
if (sock >= 0) network_destroy(sock);
if (buffer_exists(tx)) buffer_delete(tx);
if (surface_exists(surface)) surface_free(surface);
if (surface_exists(ink_surface)) surface_free(ink_surface);
