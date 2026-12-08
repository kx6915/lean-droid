# lean-droid default ad/tracker blocklist (v0.1)
#
# Format: 0.0.0.0 <domain>  -- requests to these hosts resolve nowhere.
# This is a DEFAULT block, not a forced block: the user can turn it
# off (delete / replace this file in a user build, or toggle it in
# Settings once that toggle exists -- TODO, v0.2).
#
# Scope, honestly stated: this only blocks DNS lookups for these
# exact hostnames. It does not block in-app ads served from an app's
# own domain, ads over hard-coded IPs, or ads bundled inside an app.
# It is a first layer, not a complete ad-blocker.
#
# Only ~20 well-known advertising / tracking domains are listed here
# on purpose. A thousand-line list would be unreviewable and would
# risk breaking legitimate services. Additions need a reason and a
# review, not a bulk import.
0.0.0.0 doubleclick.net
0.0.0.0 googlesyndication.com
0.0.0.0 googleadservices.com
0.0.0.0 google-analytics.com
0.0.0.0 adservice.google.com
0.0.0.0 ads.google.com
0.0.0.0 pagead2.googlesyndication.com
0.0.0.0 ads.yahoo.com
0.0.0.0 ads.facebook.com
0.0.0.0 analytics.facebook.com
0.0.0.0 ads.twitter.com
0.0.0.0 analytics.twitter.com
0.0.0.0 ads.linkedin.com
0.0.0.0 ads.tiktok.com
0.0.0.0 analytics.tiktok.com
0.0.0.0 ads.amazon.com
0.0.0.0 aax.amazon-adsystem.com
0.0.0.0 ads.mopub.com
0.0.0.0 ads.appnext.com
0.0.0.0 tracking.adjust.com
