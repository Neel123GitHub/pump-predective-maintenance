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
