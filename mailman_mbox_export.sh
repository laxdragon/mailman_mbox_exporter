#!/bin/bash
# Mailman3 HyperKitty mbox Exporter
# by Jeremy Newman <jnewman@codeweavers.com>

# Hostname on URL
mailman_host_name="list.example.com"

# Hostname for List E-mail address
mailman_host_email="example.com"

# lists to export
mlists=("announce" "discuss");

# start and end dates to export
start_year=2020
end_year=2025

# Main Loop - Lists
for mlist in "${mlists[@]}"; do
    # set URL to do curl request
    url="https://${mailman_host_name}/mailman3/hyperkitty/list/${mlist}@${mailman_host_email}/export/"
    # Loop through years
    for year in $(seq "$start_year" "$end_year"); do
        # number of weeks in year
        num_weeks=$(date -d "$year-12-31" +%U)
        # loop through weeks
        for week_num in $(seq 0 "$num_weeks"); do
            # get start and end times
            week_start=$(date -d "$year-01-01 +$((week_num * 7)) days" +%Y-%m-%d)
            week_end=$(date -d "${week_start} + 7 days" +%Y-%m-%d)
            month=$(date -d "${week_start}" +%m)
            eom=0
            # fix week end if rolls over year range
            if [[ $(date -d "${week_end}" +%Y) -gt ${year} ]]; then
                week_end=$(date -d "${year}-${month}-01 +1 month" +%Y-%m-%d)
                eom=1
            fi
            # filename of gzip
            gz="${mlist}@${mailman_host_email}-${week_start}.mbox.gz"
            # start curl request
            echo -n "Downloading (w:[${week_num}] s:[${week_start}] e:[${week_end}]) file: ${gz}..."
            curl_return=1
            curl_attempt=1
            until [ ${curl_return} -eq 0 ]; do
                curl_error=$(curl -s -S -O "${url}${gz}?start=${week_start}&end=${week_end}" 2>&1 >/dev/null)
                if [[ ! -f "$gz" ]]; then
                    # no file saved from curl, skip
                    echo " NO FILE!"
                    curl_return=0
                elif [[ $(gzip -t "${gz}" 2>&1 >/dev/null) =~ 'unexpected end of file' ]]; then
                    # gzip is trunctated, this means mailman failed downloading, so we retry
                    if [[ $curl_attempt -gt 3 ]]; then
                        # limit to 3 retries
                        echo "FAILED!"
                        [[ -n "$curl_error" ]] && echo $curl_error
                        curl_return=0
                    else
                        # do the retry and increment retry attempt
                        echo -n " RETRY..."
                        curl_attempt=$(( $curl_attempt + 1 ))
                        sleep 5
                    fi
                elif [[ $(gzip -l "$gz" 2>/dev/null | awk 'NR==2 {print $2}') -eq 0 ]]; then
                    # gzip is not corrupt, but it is empty
                    # this means mailman had no emails for time range, so skip the file
                    echo " NO DATA!"
                    [[ -n "$curl_error" ]] && echo $curl_error
                    curl_return=0
                else
                    # file downloaded successfully
                    echo " OK!"
                    curl_return=0
                fi
            done;
            # the week of year rolls over the time range, leave loop
            if [ $eom -eq 1 ]; then
                break
            fi
        done
        # merge the weeks into a single year file
        if ls "${mlist}@${mailman_host_email}-${year}-"* >/dev/null 2>&1; then
            cat "${mlist}@${mailman_host_email}-${year}-"* > "${mlist}@${mailman_host_email}-${year}.mbox.gz"
            rm "${mlist}@${mailman_host_email}-${year}-"*
        fi
    done
done
# done!