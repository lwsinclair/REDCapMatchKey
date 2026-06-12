/* REDCapEpiMatch_v1.sas - KEYMATCHER Macro Demo
   Source: code/REDCapEpiMatch_v1.sas
   Exercises: KEYMATCHER macro that merges REDCap keys with external records
   Substitution: inline mock data replaces external XLSX imports */

/* Helper: build patient ID keys from name + DOB fields */
%MACRO BUILD_KEYS(DS, OUTDS);
    DATA &OUTDS;
        SET &DS;

        LENGTH newNameLast $15 newNameFirst $15;
        newNameLast  = SCAN(COMPRESS(LEFT(Last_Name),  "*-.,' "), 1);
        newNameFirst = SCAN(COMPRESS(LEFT(First_Name), "*-.,' "), 1);
        newDOB = PUT(date_of_birth, yymmddn8.);

        tmpLast  = CATX('', SUBSTR(newNameLast,  1, 1), SUBSTR(newNameLast,  3, 8));
        tmpFirst = CATX('', SUBSTR(newNameFirst, 1, 1), SUBSTR(newNameFirst, 3, 8));
        tmpDOB01 = CATX('', SUBSTR(newDOB, 5, 2), SUBSTR(newDOB, 1, 4));

        Key01 = CATX('', newNameLast, SUBSTR(newNameFirst, 1, 6), newDOB);
        Key02 = CATX('', tmpLast,     SUBSTR(newNameFirst, 2, 8), newDOB);
        Key03 = CATX('', SUBSTR(newNameLast, 2, 6), SUBSTR(newNameFirst, 1, 6), newDOB);
        Key09 = CATX('', SUBSTR(newNameLast, 1, 5), SUBSTR(newNameFirst, 1, 4), tmpDOB01);

        DROP tmpLast tmpFirst tmpDOB01 newNameLast newNameFirst newDOB;
    RUN;
%MEND;

/* KEYMATCHER: join REDCap keys to external records on a single key column */
%MACRO KEYMATCHER(sortDS01=, sortDS02=, sortKey=);
    PROC SORT DATA=&sortDS01;
        BY &sortKey;
    RUN;
    PROC SORT DATA=&sortDS02;
        BY &sortKey;
    RUN;
    DATA KeyMatch&sortKey (DROP=Key01 Key02 Key03 Key09)
         mergeData&sortKey;
        MERGE &sortDS01 (IN=A) &sortDS02 (IN=B);
        BY &sortKey;
        IF A=1 AND B=1 THEN OUTPUT KeyMatch&sortKey;
        ELSE IF A=0 AND B=1 THEN OUTPUT mergeData&sortKey;
    RUN;
%MEND;

/* Mock REDCap source — confirmed patient records */
DATA REDCapRaw;
    INPUT Last_Name $20. First_Name $20. date_of_birth DATE9. Record_ID 3.;
    INFORMAT date_of_birth DATE9.;
    FORMAT   date_of_birth DATE9.;
    DATALINES;
SKYWALKER  ANAKIN    25MAY1977  101
ORGANA     LEIA      21OCT1956  102
SOLO       HAN       01JAN1948  103
KENOBI     OBIWAN    18MAR1957  104
;
RUN;

/* Mock merge source — external epi dataset (e.g. NEDDS / I-CARE export) */
DATA MergeRaw;
    INPUT Last_Name $20. First_Name $20. date_of_birth DATE9. EpiID $8.;
    INFORMAT date_of_birth DATE9.;
    FORMAT   date_of_birth DATE9.;
    DATALINES;
SKYWALKER  ANAKIN    25MAY1977  EPI0001
ORGANA     LEIA      21OCT1956  EPI0002
VADER      ANAKIN    25MAY1977  EPI0003
SOLO       HAN       01JAN1948  EPI0004
;
RUN;

/* Build keys on both datasets */
%BUILD_KEYS(REDCapRaw, REDCapKey);
%BUILD_KEYS(MergeRaw,  MergeDataCln);

/* Run KEYMATCHER on Key01 (full last + truncated first + full DOB)
   sortKey=Key01 means: sort BY Key01 and name outputs KeyMatchKey01/mergeDataKey01 */
%KEYMATCHER(sortDS01=REDCapKey, sortDS02=MergeDataCln, sortKey=Key01);

/* Show matched records */
PROC PRINT DATA=KeyMatchKey01;
    TITLE "Records Matched on KEY01 (Full Last + First[6] + Full DOB)";
RUN;

/* Show unmatched records remaining after Key01 pass */
PROC PRINT DATA=mergeDataKey01;
    TITLE "Records Unmatched After KEY01 Pass (fed to KEY02)";
RUN;

/* KEY02 pass on the unmatched remainder */
%KEYMATCHER(sortDS01=REDCapKey, sortDS02=mergeDataKey01, sortKey=Key02);

PROC PRINT DATA=KeyMatchKey02;
    TITLE "Records Matched on KEY02";
RUN;
