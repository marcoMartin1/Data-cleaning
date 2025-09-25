
use world_layoffs;

select * from layoffs;


-- remove duplicates 
-- standardize data 
--  Null values or blank values must be checked
-- remove any columns or rows 

-- staging ini kita mau copy raw tabel ke sini  
create Table layoffs_staging   
like layoffs;

-- create doang tabelnya masih kosong 
select * from layoffs_staging;

Insert layoffs_staging
select * from layoffs;

-- dah ini bakal keisii 
select * from layoffs_staging;


-- sekarang kita akan coba deteksi duplikatnya kita akan lihat row_numnya. Kalo 1 ya ga ada duplikat
select * , row_Number() over( partition by company , industry , total_laid_off , percentage_laid_off , `date`) as row_num from layoffs_staging;

-- lain cerita kalau row numnya lebih dari 1
with duplicate_cte as 
(
select * , row_Number() over( partition by company , location ,  industry , total_laid_off , percentage_laid_off , `date` , stage , country , funds_raised_millions) as row_num from layoffs_staging

) 

select * from duplicate_cte where row_num > 1;

-- lalu kita akan ngecek salah 1 barisnya yang row_numnya ada 2  tapi cek aja semua kolomnya buat duplikat diatas ternyata oda bukan duplikat kesalahan ini harus disadari
select * from layoffs_staging 
where company = "Casper";

--  di casper ada 1 line yang terindikasi duplikat  


-- kita mau nyoba hapus kek gini tapi ga bisa ga support. Makanya kita akan bikin tabel staging ke 2 dan menghapusnya dari tabel staging ke 2 
with duplicate_cte as 
(
select * , row_Number() over( partition by company , location ,  industry , total_laid_off , percentage_laid_off , `date` , stage , country , funds_raised_millions) as row_num from layoffs_staging

) 

delete from duplicate_cte where row_num > 1;

-- klik kanan tabel staging copy to clipboard dan klik create statement lalu paste kesini  
CREATE TABLE `layoffs_staging2` (
  `company` text,
  `location` text,
  `industry` text,
  `total_laid_off` int DEFAULT NULL,
  `percentage_laid_off` text,
  `date` text,
  `stage` text,
  `country` text,
  `funds_raised_millions` int DEFAULT NULL,
  `row_num` INT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

select * from layoffs_staging2;

Insert into layoffs_staging2
select * , row_Number() over( partition by company , location ,  industry , total_laid_off , percentage_laid_off , `date` , stage , country , funds_raised_millions) as row_num from layoffs_staging;

-- deteksi lagi 
select * from layoffs_staging2
where row_num > 1;

-- lalu beneran delete duplikatnya 

--  had an error code 1175. You just need to go to Edit-> Preferences-> SQL Editor -> and deselect the option "Safe Edits". You then have to exit and open again (save before you exit) and then run again.

-- habis jalanin setting diatas baru bisa didelete yang ini 
delete from layoffs_staging2
where row_num > 1 ;

select * from layoffs_staging2 ;

-- ngapus duplikatnya berhasil 

-- sekarang row_numnya sudah tidak dibutuhkan 
-- sekarang kita akan melakukan standardizing data 

select distinct(trim(company)) from layoffs_staging2;  

update layoffs_staging2 set company = trim(company);
 
 -- order by1  dan kita lihat saat diurutkan null dan bnalnya muncul 
select distinct(industry) from layoffs_staging2 
order by 1;

-- kalo kita lihat di Crypto di list yang diurutkan tadi ada 3 crypto yang dasarnya sama. bedanya karena spasi doang 
 
select *  from layoffs_staging2 
where industry  like 'Crypto%';
-- ubah aja jadi kek gini yang dimana Crypto Currency jadi Crypto 
update layoffs_staging2
set industry  = 'Crypto'
where industry like 'Crypto%';

-- saat standarizing dta cek aja masing2 columnya 

select distinct country 
from layoffs_staging2 order by 1;
 
-- kita menemukan masalah di United states yang ada titik maka kita akan membenarkannya script ngecek countrynya
select * 
from  layoffs_staging2 
where country like 'United States%' 
order by 8 desc;


select distinct country , Trim( Trailing '.' from country)
from layoffs_staging2
order by 1;

update layoffs_staging2
set country = Trim( Trailing '.' from country)
where country like 'United States%';


-- jika kita lihat datenya ini bertipe data text  
select `date` , 
str_to_date(`date` , '%m/%d/%Y') as formatted_date
 from layoffs_staging2;

update layoffs_staging2
set `date` = str_to_date(`date` , '%m/%d/%Y');

select `date` from layoffs_staging2 ;

-- hanya lakukan ini di staging table jangan di raw  ini akan merubah tipe data nya ke date
alter table layoffs_staging2
 Modify Column `date` Date;
 
 -- deteksi yang 2 2 nya null. data yang 2 2nya null ini bisa kita anggep ga berguna 
 select * from layoffs_staging2
 where total_laid_off IS Null
 and percentage_laid_off is null;
 
 -- cari yang null 
 select * from layoffs_staging2
 where industry  is  null  or industry  = '';
 
 
 
 -- pilih company yang kosong dari yang null  diatas
 select * 
 from layoffs_staging2
 where company = 'Airbnb';
 
 
 -- kalo kita lihat industrynya ada yang travel ada yang null di airbnb ini. kita bisa negpopulate datanya  
 select * from layoffs_staging2 t1 
 join layoffs_staging t2 on t1.company  = t2.company 

 where (t1.industry is null or t1.industry = '')
 and t2.industry is not null;
 
  select t1.industry , t2.industry from layoffs_staging2 t1 
 join layoffs_staging t2 on t1.company  = t2.company 

 where (t1.industry is null or t1.industry = '')
 and t2.industry is not null;
 
 
 update layoffs_staging2 t1 
 join layoffs_staging2 t2
 on t1.company  = t2.company 
 set t1.industry  = t2.industry
  where (t1.industry is null or t1.industry = '')
 and t2.industry is not null; 
 
 -- set semuanya jadi null 
 update layoffs_staging2
 set industry  = null
 where industry = '';
 
 -- liat lagi komparison side by sidenya  
   select t1.industry , t2.industry from layoffs_staging2 t1 
 join layoffs_staging t2 on t1.company  = t2.company 

 where (t1.industry is null or t1.industry = '')
 and t2.industry is not null;
 
 -- coba update lagi 
  update layoffs_staging2 t1 
 join layoffs_staging2 t2
 on t1.company  = t2.company 
 set t1.industry  = t2.industry
  where t1.industry is null
 and t2.industry is not null; 
 
 
  -- dan kalo kita jalankna query yang ini udh kosong karena udh kita populate dengan fungsi update diatas
   select t1.industry , t2.industry from layoffs_staging2 t1 
 join layoffs_staging t2 on t1.company  = t2.company 

 where (t1.industry is null or t1.industry = '')
 and t2.industry is not null;
 
 -- udah ke isi yang tadi ksoong 
 select * from layoffs_staging2
 where company = 'Airbnb';
 
 -- cek kalo ada null 
 select  * from layoffs_staging2
 where industry is null or industry  = '';
 -- kita cek bailey dari query diatas 
 select * from layoffs_staging2
 where company like 'Bally%';
 
 -- data ini kita ga perlu infonya
 select * from layoffs_staging2
 where total_laid_off is null
 and percentage_laid_off is null;
 
 -- hapus aja deh  
 delete from layoffs_staging2
 where total_laid_off is null
 and percentage_laid_off is null;
 
 select * from layoffs_staging2;
 
 -- hapus aja row_num udh ga kepake
 alter table layoffs_staging2
 drop column row_num;
 