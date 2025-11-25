# Mailman mbox exporter

by Jeremy Newman <jnewman@codeweavers.com>

This is a simple bash script to automate exporting a mailing list to
mbox files by year. We used this for WineHQ to get our lists out, and
since Mailman3 is farily crashy at large lists, we found that going
week by week was most reliable.

The script has retry logic, since random crashes still happed, and
a single retry attempt is usually enough. The script will do 3.

Notes:
 * Increasing the timeout in Apache/Nginx and Mailmans uwsgi.ini
   is recommneded. ```harakiri = 1200```
 * Bots love to hit the download mbox links, so addding some logic
   to the webserver to limit access to the download url is helpful.

For Apache:
```
<LocationMatch "^.*\/hyperkitty\/list\/.*\@example\.com\/export\/.*$">
    Require ip 127.0.0.1
</LocationMatch>
```

