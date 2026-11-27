package org.ohdsi.rabbitInAHat;

import java.io.File;
import java.util.List;
import org.ohdsi.rabbitInAHat.dataModel.Database;
import org.ohdsi.rabbitInAHat.dataModel.ETL;
import org.ohdsi.rabbitInAHat.dataModel.Field;
import org.ohdsi.rabbitInAHat.dataModel.ItemToItemMap;
import org.ohdsi.rabbitInAHat.dataModel.Mapping;
import org.ohdsi.rabbitInAHat.dataModel.Table;

public class RiahBenchDriver {

    private static void mapField(Mapping<Field> fMap, Table sTbl, String sCol, Table tTbl, String tCol, String logic) {
        if (sTbl == null || tTbl == null) return;
        Field sf = sTbl.getFieldByName(sCol);
        Field tf = tTbl.getFieldByName(tCol);
        if (sf != null && tf != null) {
            ItemToItemMap m = new ItemToItemMap(sf, tf);
            m.setLogic(logic);
            m.setCompleted(true);
            fMap.addSourceToTargetMap(m);
        }
    }

    private static void mapTbl(ETL etl, String srcName, String tgtName, String logic) {
        Table st = etl.getSourceDatabase().getTableByName(srcName);
        Table tt = etl.getTargetDatabase().getTableByName(tgtName);
        if (st == null || tt == null) return;
        ItemToItemMap tm = new ItemToItemMap(st, tt);
        tm.setLogic(logic);
        tm.setCompleted(true);
        etl.getTableToTableMapping().addSourceToTargetMap(tm);
    }

    public static void main(String[] args) throws Exception {
        if (args.length < 2) {
            System.err.println("Usage: RiahBenchDriver bench <scanReportXlsx> <outDir> | read_test <riahJsonGz>");
            System.exit(1);
        }
        String mode = args[0];
        if ("read_test".equals(mode)) {
            String gzPath = args[1];
            ETL etl = ETL.fromFile(gzPath, ETL.FileFormat.GzipJson);
            List<ItemToItemMap> tmaps = etl.getTableToTableMapping().getSourceToTargetMaps();
            int nFields = 0;
            for (ItemToItemMap tm : tmaps) {
                Table st = (Table) tm.getSourceItem();
                Table tt = (Table) tm.getTargetItem();
                nFields += etl.getFieldToFieldMapping(st, tt).getSourceToTargetMaps().size();
            }
            System.out.println("JAVA_READ_OK: table_maps=" + tmaps.size() + " field_maps=" + nFields);
            return;
        }

        if ("bench".equals(mode)) {
            String scanXlsx = args[1];
            String outDir = args[2];
            new File(outDir).mkdirs();

            long t0 = System.nanoTime();
            Database srcDb = Database.generateModelFromScanReport(scanXlsx);
            Database cdmDb = Database.generateCDMModel(Database.CDMVersion.CDMV54);
            ETL etl = new ETL(srcDb, cdmDb);

            mapTbl(etl, "patients.csv", "person", "Map Synthea patients to OMOP person");
            Table pSrc = srcDb.getTableByName("patients.csv");
            Table pTgt = cdmDb.getTableByName("person");
            Mapping<Field> pf = etl.getFieldToFieldMapping(pSrc, pTgt);
            mapField(pf, pSrc, "Id", pTgt, "person_id", "Hash or surrogate BIGINT ID");
            mapField(pf, pSrc, "GENDER", pTgt, "gender_concept_id", "M->8507, F->8532");
            mapField(pf, pSrc, "BIRTHDATE", pTgt, "year_of_birth", "EXTRACT(YEAR)");
            mapField(pf, pSrc, "BIRTHDATE", pTgt, "month_of_birth", "EXTRACT(MONTH)");
            mapField(pf, pSrc, "BIRTHDATE", pTgt, "day_of_birth", "EXTRACT(DAY)");
            mapField(pf, pSrc, "RACE", pTgt, "race_concept_id", "Map Synthea race");
            mapField(pf, pSrc, "ETHNICITY", pTgt, "ethnicity_concept_id", "Map Synthea ethnicity");
            mapField(pf, pSrc, "GENDER", pTgt, "gender_source_value", "Direct copy");

            mapTbl(etl, "encounters.csv", "visit_occurrence", "Map Synthea encounters to visit_occurrence");
            Table eSrc = srcDb.getTableByName("encounters.csv");
            Table vTgt = cdmDb.getTableByName("visit_occurrence");
            Mapping<Field> ef = etl.getFieldToFieldMapping(eSrc, vTgt);
            mapField(ef, eSrc, "Id", vTgt, "visit_occurrence_id", "Surrogate BIGINT");
            mapField(ef, eSrc, "PATIENT", vTgt, "person_id", "FK to person");
            mapField(ef, eSrc, "ENCOUNTERCLASS", vTgt, "visit_concept_id", "inpatient->9201, ambulatory->9202");
            mapField(ef, eSrc, "START", vTgt, "visit_start_date", "CAST DATE");
            mapField(ef, eSrc, "STOP", vTgt, "visit_end_date", "CAST DATE");
            mapField(ef, eSrc, "ENCOUNTERCLASS", vTgt, "visit_source_value", "Direct copy");

            mapTbl(etl, "conditions.csv", "condition_occurrence", "Map Synthea conditions");
            Table cSrc = srcDb.getTableByName("conditions.csv");
            Table cTgt = cdmDb.getTableByName("condition_occurrence");
            Mapping<Field> cf = etl.getFieldToFieldMapping(cSrc, cTgt);
            mapField(cf, cSrc, "PATIENT", cTgt, "person_id", "FK to person");
            mapField(cf, cSrc, "ENCOUNTER", cTgt, "visit_occurrence_id", "FK to visit");
            mapField(cf, cSrc, "CODE", cTgt, "condition_concept_id", "SNOMED lookup");
            mapField(cf, cSrc, "START", cTgt, "condition_start_date", "CAST DATE");
            mapField(cf, cSrc, "CODE", cTgt, "condition_source_value", "SNOMED code");

            mapTbl(etl, "medications.csv", "drug_exposure", "Map Synthea medications");
            Table mSrc = srcDb.getTableByName("medications.csv");
            Table dTgt = cdmDb.getTableByName("drug_exposure");
            Mapping<Field> mf = etl.getFieldToFieldMapping(mSrc, dTgt);
            mapField(mf, mSrc, "PATIENT", dTgt, "person_id", "FK to person");
            mapField(mf, mSrc, "ENCOUNTER", dTgt, "visit_occurrence_id", "FK to visit");
            mapField(mf, mSrc, "CODE", dTgt, "drug_concept_id", "RxNorm lookup");
            mapField(mf, mSrc, "START", dTgt, "drug_exposure_start_date", "CAST DATE");
            mapField(mf, mSrc, "STOP", dTgt, "drug_exposure_end_date", "CAST DATE");
            mapField(mf, mSrc, "CODE", dTgt, "drug_source_value", "RxNorm code");

            mapTbl(etl, "procedures.csv", "procedure_occurrence", "Map Synthea procedures");
            Table prSrc = srcDb.getTableByName("procedures.csv");
            Table prTgt = cdmDb.getTableByName("procedure_occurrence");
            Mapping<Field> prf = etl.getFieldToFieldMapping(prSrc, prTgt);
            mapField(prf, prSrc, "PATIENT", prTgt, "person_id", "FK to person");
            mapField(prf, prSrc, "ENCOUNTER", prTgt, "visit_occurrence_id", "FK to visit");
            mapField(prf, prSrc, "CODE", prTgt, "procedure_concept_id", "SNOMED lookup");
            mapField(prf, prSrc, "DATE", prTgt, "procedure_date", "CAST DATE");
            mapField(prf, prSrc, "CODE", prTgt, "procedure_source_value", "Direct copy");

            mapTbl(etl, "observations.csv", "measurement", "Map Synthea observations");
            Table oSrc = srcDb.getTableByName("observations.csv");
            Table msTgt = cdmDb.getTableByName("measurement");
            Mapping<Field> of = etl.getFieldToFieldMapping(oSrc, msTgt);
            mapField(of, oSrc, "PATIENT", msTgt, "person_id", "FK to person");
            mapField(of, oSrc, "ENCOUNTER", msTgt, "visit_occurrence_id", "FK to visit");
            mapField(of, oSrc, "CODE", msTgt, "measurement_concept_id", "LOINC lookup");
            mapField(of, oSrc, "DATE", msTgt, "measurement_date", "CAST DATE");
            mapField(of, oSrc, "VALUE", msTgt, "value_source_value", "Direct value");
            mapField(of, oSrc, "CODE", msTgt, "measurement_source_value", "LOINC code");

            mapTbl(etl, "organizations.csv", "care_site", "Map Synthea organizations");
            mapTbl(etl, "providers.csv", "provider", "Map Synthea providers");
            long t1 = System.nanoTime();

            String gzPath = new File(outDir, "java_etl.json.gz").getAbsolutePath();
            etl.save(gzPath, ETL.FileFormat.GzipJson);
            long t2 = System.nanoTime();

            boolean htmlOk = false;
            boolean mdOk = false;
            boolean docxOk = false;
            try {
                new ETLMarkupDocumentGenerator(etl).generate(new File(outDir, "java_doc.html").getAbsolutePath(), ETLMarkupDocumentGenerator.DocumentType.HTML);
                htmlOk = true;
            } catch (Throwable ex) {
                System.err.println("HTML_MARKUP_FAILED: " + ex.getClass().getName() + ": " + ex.getMessage());
            }
            try {
                new ETLMarkupDocumentGenerator(etl).generate(new File(outDir, "java_doc.md").getAbsolutePath(), ETLMarkupDocumentGenerator.DocumentType.MARKDOWN);
                mdOk = true;
            } catch (Throwable ex) {
                System.err.println("MD_MARKUP_FAILED: " + ex.getClass().getName() + ": " + ex.getMessage());
            }
            try {
                ETLWordDocumentGenerator.generate(etl, new File(outDir, "java_doc.docx").getAbsolutePath());
                docxOk = true;
            } catch (Throwable ex) {
                System.err.println("DOCX_FAILED: " + ex.getClass().getName() + ": " + ex.getMessage());
            }
            long t3 = System.nanoTime();

            File sqlDir = new File(outDir, "java_sql");
            sqlDir.mkdirs();
            boolean sqlOk = false;
            try {
                new SQLGenerator(etl, sqlDir.getAbsolutePath()).generate();
                sqlOk = true;
            } catch (Throwable ex) {
                System.err.println("SQL_FAILED: " + ex.getClass().getName() + ": " + ex.getMessage());
            }
            long t4 = System.nanoTime();

            // Poisoned spec check (missing NOT NULL + raw SSN -> person_source_value): Java allows silently
            ETL badEtl = new ETL(srcDb, cdmDb);
            mapTbl(badEtl, "patients.csv", "person", "Poisoned test");
            Mapping<Field> bf = badEtl.getFieldToFieldMapping(pSrc, pTgt);
            mapField(bf, pSrc, "SSN", pTgt, "person_source_value", "Direct copy of SSN");
            badEtl.save(new File(outDir, "java_poisoned.json.gz").getAbsolutePath(), ETL.FileFormat.GzipJson);

            int sqlFiles = sqlDir.listFiles() != null ? sqlDir.listFiles().length : 0;
            System.out.println("JAVA_BENCH_OK htmlOk=" + htmlOk + " mdOk=" + mdOk + " docxOk=" + docxOk + " sqlOk=" + sqlOk);
            System.out.println(String.format("load_build_sec=%.4f", (t1 - t0) / 1e9));
            System.out.println(String.format("save_gz_sec=%.4f", (t2 - t1) / 1e9));
            System.out.println(String.format("docs_sec=%.4f", (t3 - t2) / 1e9));
            System.out.println(String.format("sql_sec=%.4f", (t4 - t3) / 1e9));
            System.out.println(String.format("total_sec=%.4f", (t4 - t0) / 1e9));
            System.out.println("table_maps=" + etl.getTableToTableMapping().getSourceToTargetMaps().size());
            System.out.println("sql_files=" + sqlFiles);
            System.out.println("gz_bytes=" + new File(gzPath).length());
            System.out.println("src_tables=" + srcDb.getTables().size() + " cdm_tables=" + cdmDb.getTables().size());
        }
    }
}
