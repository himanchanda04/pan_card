create table stg_pan_number_dataset(
pan_number  text
);

select *
from stg_pan_number_dataset;

-- identify & handle missing data
select *
from stg_pan_number_dataset
where pan_number is null;

-- check for duplicates
select pan_number, count(1)
from stg_pan_number_dataset
group by pan_number
having  count(1) > 1;

-- find leading / trailing spaces
select *
from stg_pan_number_dataset
where pan_number <> trim(pan_number)

-- correct letter case 
select *
from stg_pan_number_dataset
where pan_number <> Upper(pan_number);

-- cleaned pan numbers

select distinct Upper(pan_number)
from stg_pan_number_dataset
where pan_number is not null
and trim(pan_number) <> '';

-- pan number is exactly 10 characters long.
-- we need to create a function to check adjacent Characters -- VGLOD3180G --> VGLOD

create or replace function fn_check_adjacent_character (p_str text)
returns boolean
language plpgsql
as $$
begin
 for i in 1..(length(p_str) - 1)
 	loop 
	 	if substring(p_str, i, 1) = substring(p_str, i + 1, 1)
		 then 
			 return true; -- characters are adjacent
		 end if;
	end loop;
	return false; -- characters are not adjacent, they are same
end;
$$

select fn_check_adjacent_character ('VBLOD')


-- Function to check if sequential characters are used -- (ABCDE)

create or replace function fn_check_sequential_character (p_str text)
returns boolean
language plpgsql
as $$
begin
 for i in 1..(length(p_str) - 1)
 	loop 
	 	if ascii(substring(p_str, i+1 , 1)) - ascii(substring(p_str, i, 1)) <> 1
		 then 
			 return false;-- string doesnot form a sequence
			end if;
	end loop;
	return true; -- string form a sequence
end;
$$

select fn_check_sequential_character('ABCDE');
select fn_check_sequential_character('ABCXE');

-- REGULAR EXPRESSIONS TO VALIDATE PAN NUMBERS -- AHGVE1276F
select *
from stg_pan_number_dataset
where pan_number ~ '^[A-Z]{5}[0-9]{4}[A-Z]$';

-- Valid and unvalid pan numbers
with cte_cleaned as(
			select distinct Upper(pan_number) as pan_number
			from stg_pan_number_dataset
			where pan_number is not null
			and trim(pan_number) <> ''),
    cte_valid_pans as(
			select *
			from cte_cleaned
			where fn_check_adjacent_character(pan_number) = false
			and fn_check_sequential_character(substring(pan_number, 1, 5)) = false
			and fn_check_sequential_character(substring(pan_number, 6, 4)) = false
			and pan_number ~ '^[A-Z]{5}[0-9]{4}[A-Z]$')
select cc.pan_number,
case when vld.pan_number is not null
	then 'Valid_pan'
	else 'invalid_pan'
	end as status
from cte_cleaned cc
left join cte_valid_pans vld
	on cc.pan_number = vld.pan_number;
-- create view
create or replace view vw_valid_invalid_pan
as
with cte_cleaned as(
			select distinct Upper(pan_number) as pan_number
			from stg_pan_number_dataset
			where pan_number is not null
			and trim(pan_number) <> ''),
    cte_valid_pans as(
			select *
			from cte_cleaned
			where fn_check_adjacent_character(pan_number) = false
			and fn_check_sequential_character(substring(pan_number, 1, 5)) = false
			and fn_check_sequential_character(substring(pan_number, 6, 4)) = false
			and pan_number ~ '^[A-Z]{5}[0-9]{4}[A-Z]$')
select cc.pan_number,
case when vld.pan_number is not null
	then 'Valid_pan'
	else 'invalid_pan'
	end as status
from cte_cleaned cc
left join cte_valid_pans vld
	on cc.pan_number = vld.pan_number;

select *
from vw_valid_invalid_pan

-- create summary reports
with cte as
		(select 
		(select count(*)from stg_pan_number_dataset) as total_processed_records,
		count(1) filter(where status = 'Valid_pan') as total_valid_pan
		,count(1) filter(where status = 'invalid_pan') as total_invalid_pan
		from vw_valid_invalid_pan)
select total_processed_records,total_valid_pan, total_invalid_pan,
total_processed_records -(total_valid_pan + total_invalid_pan) as total_missing_pans
from cte;
