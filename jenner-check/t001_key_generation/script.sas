/* REDCapEpiMatch_v1.sas - Key Generation Demo
   Source: code/REDCapEpiMatch_v1.sas
   Substitution: replaced PROC IMPORT from XLSX with inline DATALINES
   Uses WORK library in place of external named library */

/* Mock REDCap patient data (Last_Name, First_Name, date_of_birth) */
DATA REDCapRawData;
    INPUT Last_Name $20. First_Name $20. date_of_birth DATE9.;
    INFORMAT date_of_birth DATE9.;
    FORMAT date_of_birth DATE9.;
    DATALINES;
SKYWALKER  ANAKIN  25MAY1977
ORGANA     LEIA    21OCT1956
SOLO       HAN     01JAN1948
KENOBI     OBI-WAN 18MAR1957
;
RUN;

/* Uppercase all char variables */
%MACRO UPCASE_ALL(LIB, DS);
    DATA &DS;
        SET &DS;
        Last_Name  = UPCASE(Last_Name);
        First_Name = UPCASE(First_Name);
    RUN;
%MEND;

%UPCASE_ALL(WORK, REDCapRawData);

/* CREATE DATASET WITH PATIENT ID KEYS FROM REDCAP DATASET */
DATA REDCapKey;
    SET REDCapRawData;

    REDCapKeyEngr = 1;

    LENGTH newNameLast $15;
    newNameLast=SCAN(COMPRESS(LEFT(Last_Name),"*-.,' "),1);

    LENGTH newNameFirst $15;
    newNameFirst=SCAN(COMPRESS(LEFT(First_Name),"*-.,' "),1);

    newDOB=PUT(date_of_birth, yymmddn8.);

    tmpLastName  = CATX('', SUBSTR(newNameLast,  1, 1), SUBSTR(newNameLast,  3, 8));
    tmpFirstName = CATX('', SUBSTR(newNameFirst, 1, 1), SUBSTR(newNameFirst, 3, 8));
    tmpNewDOB01  = CATX('', SUBSTR(newDOB, 5, 2), SUBSTR(newDOB, 1, 4));
    tmpNewDOB02  = CATX('', SUBSTR(newDOB, 7, 2), SUBSTR(newDOB, 1, 4));

    Key01 = CATX('', newNameLast,              SUBSTR(newNameFirst, 1, 6), newDOB);
    Key02 = CATX('', tmpLastName,              SUBSTR(newNameFirst, 2, 8), newDOB);
    Key03 = CATX('', SUBSTR(newNameLast,  2, 6), SUBSTR(newNameFirst, 1, 6), newDOB);
    Key04 = CATX('', newNameLast,              SUBSTR(newNameFirst, 1, 3), newDOB);
    Key05 = CATX('', SUBSTR(newNameLast,  3, 3), SUBSTR(newNameFirst, 1, 3), newDOB);
    Key06 = CATX('', SUBSTR(newNameLast,  1, 4), SUBSTR(newNameFirst, 1, 4), newDOB);
    Key07 = CATX('', tmpLastName,              SUBSTR(newNameFirst, 2, 8), tmpNewDOB01);
    Key08 = CATX('', tmpLastName,              SUBSTR(newNameFirst, 2, 8), tmpNewDOB02);
    Key09 = CATX('', SUBSTR(newNameLast,  1, 5), SUBSTR(newNameFirst, 1, 4), tmpNewDOB01);
    Key10 = CATX('', tmpFirstName,             SUBSTR(newNameLast,  2, 8), tmpNewDOB01);
    Key11 = CATX('', tmpFirstName,             SUBSTR(newNameLast,  2, 8), tmpNewDOB02);
    Key12 = CATX('', SUBSTR(newNameFirst, 1, 5), SUBSTR(newNameLast,  1, 4), tmpNewDOB01);
    Key13 = CATX('', SUBSTR(newNameFirst, 1, 5), SUBSTR(newNameLast,  1, 4), tmpNewDOB02);

    DROP tmpLastName tmpFirstName tmpNewDOB01 tmpNewDOB02;
RUN;

PROC PRINT DATA=REDCapKey;
    VAR Last_Name First_Name date_of_birth Key01 Key02 Key03 Key04 Key05 Key06;
    TITLE "REDCap Patient ID Keys (KEY01-KEY06)";
RUN;

PROC PRINT DATA=REDCapKey;
    VAR Last_Name Key07 Key08 Key09 Key10 Key11 Key12 Key13;
    TITLE "REDCap Patient ID Keys (KEY07-KEY13)";
RUN;
