#!/bin/bash

LOG_FILE="sample.log"

echo "===== Log File Analysis ====="
echo ""

# 1. Request Counts
total_requests=$(wc -l < "$LOG_FILE")
get_requests=$(grep '"GET' "$LOG_FILE" | wc -l)
post_requests=$(grep '"POST' "$LOG_FILE" | wc -l)

echo "1. Request Counts:"
echo "Total Requests: $total_requests"
echo "GET Requests: $get_requests"
echo "POST Requests: $post_requests"
echo ""

# 2. Unique IP Addresses
unique_ips=$(awk '{print $1}' "$LOG_FILE" | sort | uniq | wc -l)
echo "2. Unique IPs: $unique_ips"

echo "GET and POST requests per IP:"
awk '{
    ip=$1
    method=$6
    if (method=="\"GET") get[ip]++
    else if (method=="\"POST") post[ip]++
}
END {
    for (ip in get) print ip, "GET:", get[ip]
    for (ip in post) print ip, "POST:", post[ip]
}' "$LOG_FILE"
echo ""

# 3. Failure Requests
failures=$(awk '$9 ~ /^[45]/ {count++} END {print count}' "$LOG_FILE")
fail_percent=$(awk -v total="$total_requests" -v fail="$failures" 'BEGIN {printf "%.2f", (fail/total)*100}')

echo "3. Failures:"
echo "Failed Requests (4xx/5xx): $failures"
echo "Failure Percentage: $fail_percent%"
echo ""

# 4. Top User
top_user=$(awk '{print $1}' "$LOG_FILE" | sort | uniq -c | sort -nr | head -1)
echo "4. Most Active IP:"
echo "$top_user"
echo ""

# 5. Daily Request Averages
echo "5. Daily Average Requests:"
awk '{
    match($4, /\[([0-9]{2}\/[A-Za-z]+\/[0-9]{4})/, date)
    day_count[date[1]]++
}
END {
    total=0
    days=0
    for (d in day_count) {
        total += day_count[d]
        days++
    }
    avg = (days > 0) ? total / days : 0
    printf "Average: %.2f requests/day\n", avg
}' "$LOG_FILE"
echo ""

# 6. Failure Analysis by Day
echo "6. Failures by Day:"
awk '$9 ~ /^[45]/ {
    match($4, /\[([0-9]{2}\/[A-Za-z]+\/[0-9]{4})/, date)
    fail_day[date[1]]++
}
END {
    for (d in fail_day) print d, fail_day[d]
}' "$LOG_FILE" | sort -k2 -nr | head
echo ""

# 7. Request by Hour
echo "7. Requests per Hour:"
awk '{
    match($4, /[0-9]{2}\/[A-Za-z]+\/[0-9]{4}:([0-9]{2})/, hour)
    h = hour[1]
    hour_count[h]++
}
END {
    for (h in hour_count) print h ":00", hour_count[h]
}' "$LOG_FILE" | sort -n
echo ""

# 8. Status Code Breakdown
echo "8. Status Codes:"
awk '{code=$9; status[code]++}
END {
    for (s in status) print s, status[s]
}' "$LOG_FILE" | sort -k2 -nr
echo ""

# 9. Most Active User by Method
echo "9. Top GET and POST IPs:"
echo "GET:"
grep '"GET' "$LOG_FILE" | awk '{print $1}' | sort | uniq -c | sort -nr | head -1
echo "POST:"
grep '"POST' "$LOG_FILE" | awk '{print $1}' | sort | uniq -c | sort -nr | head -1
echo ""

# 10. Failure Patterns (by hour/day)
echo "10. Failure Patterns by Time:"
awk '$9 ~ /^[45]/ {
    match($4, /\[([0-9]{2}\/[A-Za-z]+\/[0-9]{4}):([0-9]{2})/, t)
    time = t[1] " " t[2] ":00"  # Correctly format the time
    fails[time]++  # Increment failure count for that time
}
END {
    for (time in fails) print time, fails[time]  # Output the failures by time
}' "$LOG_FILE" | sort -k2 -nr | head

echo ""

echo "11. Request Trend Summary:"
awk '{
    match($4, /[0-9]{2}\/[A-Za-z]+\/[0-9]{4}:([0-9]{2})/, hour)
    h = hour[1]
    hour_count[h]++
}
END {
    max=0; min=999999
    for (h in hour_count) {
        if (hour_count[h] > max) {
            max = hour_count[h]
            peak = h
        }
        if (hour_count[h] < min) {
            min = hour_count[h]
            low = h
        }
    }
    print "Peak Hour:", peak ":00 with", max, "requests"
    print "Lowest Hour:", low ":00 with", min, "requests"
}' "$LOG_FILE"
