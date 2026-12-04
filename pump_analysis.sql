/* QUERY-1
        This query helps us to understand the exact points at which
        the machine's status has been compromised by visualising the 
        timestamps at which the machine's status is "BROKEN" and its
        prior recorded status is not "BROKEN".
*/

        with status_history as (
        select timestamp,machine_status,
        lag(machine_status) over (order by timestamp) as prev_status
        from pump_data;
        )
        select timestamp,machine_status,prev_status from status_history
        where machine_status = 'BROKEN' and prev_status != 'BROKEN';

/* QUERY-2
        This query helps us to understand for what percentage of time 
        has the machine's status been in a certain status.
*/

        select machine_status,count(*) as row_count ,
        round(count(*) * 100.0 / (select count(*) from pump_data),4) 
        as percentage_of_said_status 
        from pump_data
        group by machine_status;

/* QUERY-3
        This query helps us to understand the reading of the sensors
        by checking the average value and the maximum value of
        three of the sensors chosen at random.
*/

        select machine_status,
        round(avg(sensor_00),04) as avg_of_Sensor_0,
        round(avg(sensor_04),04) as avg_of_sensor_4,
        round(avg(sensor_10),04) as avg_of_sensor_10,
        max(sensor_00) as max_of_sensor_0,
        max(sensor_04) as max_of_sensor_4,
        max(sensor_10) as max_of_sensor_10 
        from pump_data
        group by machine_status;


/* QUERY-4
        This query helps us to visualise for how much time(in hours) 
        the machine's status has been in the downtime it logs the
        breaking point and the end of recovery point to calculate the
        time.
*/

        with status_flags as(
                select timestamp,
                case when machine_status = 'NORMAL' then 0
                when machine_status = 'BROKEN' then 1
                when machine_status = 'RECOVERING' then 1
                end as is_down from pump_data
        ),

        state_changes as(
                select timestamp,is_down,
                lag(is_down) over (order by timestamp) as prev_down 
                from status_flags
        ),

        downtime_events as(
                select timestamp as failure_start ,prev_down, is_down,
                lead(timestamp) over (order by timestamp) as recovery_end
                from state_changes
                where is_down != prev_down
        )

        select failure_start,recovery_end,
        ROUND((julianday(recovery_end)-julianday(failure_start))*24,2) as downtime_hours
        from downtime_events
        where is_down = 1;

/* QUERY-5
        This query helps us understand how the sensors behave before 
        the machine breaks down by looking at the average readings
        of three sensors an hour before they breakdown.
*/

        with status_history as(
        select timestamp,machine_status,
        lag(machine_status) over (order by timestamp) as prev_status
        from pump_data
        ),

        failures as(
        select timestamp as failure_time
        from status_history
        where machine_status = 'BROKEN' and prev_status != 'BROKEN'
        )

        SELECT 
        f.failure_time,
        COUNT(p.timestamp) AS minutes_logged,
        ROUND(AVG(p.sensor_00), 2) AS pre_fail_avg_s00,
        ROUND(AVG(p.sensor_04), 2) AS pre_fail_avg_s04,
        ROUND(AVG(p.sensor_10), 2) AS pre_fail_avg_s10
        FROM failures f
        JOIN pump_data p
        ON p.timestamp >= datetime(f.failure_time, '-60 minutes')
        AND p.timestamp < f.failure_time
        GROUP BY f.failure_time
        ORDER BY f.failure_time;
        