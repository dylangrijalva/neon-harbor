# Neon Harbor site and wishlist

Run `npm run marketing` with Node 24 or newer and open [the local site](http://127.0.0.1:4173). The HTML, art, fonts, original music, captions and video are local. The game and its server are independent of this process.

## Signups

Each unique address appears once in the SQLite table `wishlist`. Signups are for a launch announcement only. The application collects addresses without sending mail, verifying ownership or connecting to a storefront. A release mailing needs a delivery service and a way to handle address verification and removal requests.

The cookie `nh_wishlist` is opaque and HttpOnly. A hashed token associates a signup with one browser for up to a year. Selecting **Wishlisted** and **Remove from wishlist** withdraws that browser’s request. The address stays until the last browser has withdrawn. Clearing cookies removes the ability to manage that request from the browser. Duplicate responses never reveal who else signed up.

To check the total privately on the host, run this from the project root.

```sh
sqlite3 .local/wishlist.sqlite 'SELECT count(*) FROM wishlist;'
```

Keep the database, its journal, backups and any exports private. The normal table includes `email` and `created_at`. To honor an address-wide removal request, delete its claims and then its list row in one transaction using a bound address parameter.

## Operating the site

- The default address is `127.0.0.1:4173`. Override `HOST` and `PORT` for a different listener. Use `WISHLIST_DB` for a writable, persistent database outside `marketing/public`.
- Run the Node process behind HTTPS with the original Host and a trusted `X-Forwarded-Proto` header. Serve the site and API from the same origin. A static copy alone cannot handle signups.
- The built-in limit is 30 changes per minute per socket address. Behind a shared proxy, set per-client limits at the proxy and review the shared limit before opening registration.
- The API accepts `POST /api/wishlist` with a JSON object containing `email`. GET returns the current browser’s saved state. DELETE withdraws the current claim.
- Run `npm run test:marketing` for server tests. After `npm ci`, run `npm run test:browser` with Chrome installed. Both use temporary databases.
- Edit copy and navigation in `public/index.html`, interactions in `public/site.js`, and layouts in `public/style.css`. Run `node marketing/cover.mjs` for the repository cover and `swift marketing/tools/make-teaser.swift` for the captioned video edit on a Mac with FFmpeg.

To refresh all release media, first capture the native routes listed in `tools/check.sh`, including the dance. On macOS install Swift, FFmpeg, WebP's `cwebp` and Chrome, then run `npm ci` and `npm run marketing:media`. The script regenerates the fourteen game stills, theme, animated dance, teaser and cover.
