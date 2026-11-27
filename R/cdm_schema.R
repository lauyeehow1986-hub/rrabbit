.rrh_mk_tbl <- function(table_name, cdm_group, fields_list, schema_version = "5.4") {
  n <- length(fields_list)
  data.frame(
    table_name = rep(table_name, n),
    column_name = vapply(fields_list, `[[`, character(1L), 1L),
    data_type = vapply(fields_list, `[[`, character(1L), 2L),
    is_required = vapply(fields_list, `[[`, logical(1L), 3L),
    is_primary_key = vapply(fields_list, `[[`, logical(1L), 4L),
    fk_table = vapply(fields_list, `[[`, character(1L), 5L),
    fk_column = vapply(fields_list, `[[`, character(1L), 6L),
    cdm_group = rep(cdm_group, n),
    schema_version = rep(schema_version, n),
    stringsAsFactors = FALSE
  )
}

.rrh_core_cdm_fields <- function(version = "5.4", include_mi_cdm = TRUE, include_stem = TRUE) {
  is_54 <- identical(version, "5.4") || identical(version, "mi_cdm") || identical(version, "stem")
  # Tuple format: list(column_name, data_type, is_required, is_primary_key, fk_table, fk_column)
  tbls <- list(
    .rrh_mk_tbl("location", "health_system", list(
      list("location_id", "BIGINT", TRUE, TRUE, "", ""),
      list("address_1", "VARCHAR(50)", FALSE, FALSE, "", ""),
      list("address_2", "VARCHAR(50)", FALSE, FALSE, "", ""),
      list("city", "VARCHAR(50)", FALSE, FALSE, "", ""),
      list("state", "VARCHAR(2)", FALSE, FALSE, "", ""),
      list("zip", "VARCHAR(9)", FALSE, FALSE, "", ""),
      list("county", "VARCHAR(20)", FALSE, FALSE, "", ""),
      list("location_source_value", "VARCHAR(50)", FALSE, FALSE, "", ""),
      list("country_concept_id", "INTEGER", FALSE, FALSE, "concept", "concept_id"),
      list("country_source_value", "VARCHAR(80)", FALSE, FALSE, "", ""),
      list("latitude", "DOUBLE", FALSE, FALSE, "", ""),
      list("longitude", "DOUBLE", FALSE, FALSE, "", "")
    ), version),
    .rrh_mk_tbl("care_site", "health_system", list(
      list("care_site_id", "BIGINT", TRUE, TRUE, "", ""),
      list("care_site_name", "VARCHAR(255)", FALSE, FALSE, "", ""),
      list("place_of_service_concept_id", "INTEGER", FALSE, FALSE, "concept", "concept_id"),
      list("location_id", "BIGINT", FALSE, FALSE, "location", "location_id"),
      list("care_site_source_value", "VARCHAR(50)", FALSE, FALSE, "", ""),
      list("place_of_service_source_value", "VARCHAR(50)", FALSE, FALSE, "", "")
    ), version),
    .rrh_mk_tbl("provider", "health_system", list(
      list("provider_id", "BIGINT", TRUE, TRUE, "", ""),
      list("provider_name", "VARCHAR(255)", FALSE, FALSE, "", ""),
      list("npi", "VARCHAR(20)", FALSE, FALSE, "", ""),
      list("dea", "VARCHAR(20)", FALSE, FALSE, "", ""),
      list("specialty_concept_id", "INTEGER", FALSE, FALSE, "concept", "concept_id"),
      list("care_site_id", "BIGINT", FALSE, FALSE, "care_site", "care_site_id"),
      list("year_of_birth", "INTEGER", FALSE, FALSE, "", ""),
      list("gender_concept_id", "INTEGER", FALSE, FALSE, "concept", "concept_id"),
      list("provider_source_value", "VARCHAR(50)", FALSE, FALSE, "", ""),
      list("specialty_source_value", "VARCHAR(50)", FALSE, FALSE, "", ""),
      list("specialty_source_concept_id", "INTEGER", FALSE, FALSE, "concept", "concept_id"),
      list("gender_source_value", "VARCHAR(50)", FALSE, FALSE, "", ""),
      list("gender_source_concept_id", "INTEGER", FALSE, FALSE, "concept", "concept_id")
    ), version),
    .rrh_mk_tbl("person", "clinical", list(
      list("person_id", "BIGINT", TRUE, TRUE, "", ""),
      list("gender_concept_id", "INTEGER", TRUE, FALSE, "concept", "concept_id"),
      list("year_of_birth", "INTEGER", TRUE, FALSE, "", ""),
      list("month_of_birth", "INTEGER", FALSE, FALSE, "", ""),
      list("day_of_birth", "INTEGER", FALSE, FALSE, "", ""),
      list("birth_datetime", "TIMESTAMP", FALSE, FALSE, "", ""),
      list("race_concept_id", "INTEGER", TRUE, FALSE, "concept", "concept_id"),
      list("ethnicity_concept_id", "INTEGER", TRUE, FALSE, "concept", "concept_id"),
      list("location_id", "BIGINT", FALSE, FALSE, "location", "location_id"),
      list("provider_id", "BIGINT", FALSE, FALSE, "provider", "provider_id"),
      list("care_site_id", "BIGINT", FALSE, FALSE, "care_site", "care_site_id"),
      list("person_source_value", "VARCHAR(50)", FALSE, FALSE, "", ""),
      list("gender_source_value", "VARCHAR(50)", FALSE, FALSE, "", ""),
      list("gender_source_concept_id", "INTEGER", FALSE, FALSE, "concept", "concept_id"),
      list("race_source_value", "VARCHAR(50)", FALSE, FALSE, "", ""),
      list("race_source_concept_id", "INTEGER", FALSE, FALSE, "concept", "concept_id"),
      list("ethnicity_source_value", "VARCHAR(50)", FALSE, FALSE, "", ""),
      list("ethnicity_source_concept_id", "INTEGER", FALSE, FALSE, "concept", "concept_id")
    ), version),
    .rrh_mk_tbl("observation_period", "clinical", list(
      list("observation_period_id", "BIGINT", TRUE, TRUE, "", ""),
      list("person_id", "BIGINT", TRUE, FALSE, "person", "person_id"),
      list("observation_period_start_date", "DATE", TRUE, FALSE, "", ""),
      list("observation_period_end_date", "DATE", TRUE, FALSE, "", ""),
      list("period_type_concept_id", "INTEGER", TRUE, FALSE, "concept", "concept_id")
    ), version),
    .rrh_mk_tbl("visit_occurrence", "clinical", list(
      list("visit_occurrence_id", "BIGINT", TRUE, TRUE, "", ""),
      list("person_id", "BIGINT", TRUE, FALSE, "person", "person_id"),
      list("visit_concept_id", "INTEGER", TRUE, FALSE, "concept", "concept_id"),
      list("visit_start_date", "DATE", TRUE, FALSE, "", ""),
      list("visit_start_datetime", "TIMESTAMP", FALSE, FALSE, "", ""),
      list("visit_end_date", "DATE", TRUE, FALSE, "", ""),
      list("visit_end_datetime", "TIMESTAMP", FALSE, FALSE, "", ""),
      list("visit_type_concept_id", "INTEGER", TRUE, FALSE, "concept", "concept_id"),
      list("provider_id", "BIGINT", FALSE, FALSE, "provider", "provider_id"),
      list("care_site_id", "BIGINT", FALSE, FALSE, "care_site", "care_site_id"),
      list("visit_source_value", "VARCHAR(50)", FALSE, FALSE, "", ""),
      list("visit_source_concept_id", "INTEGER", FALSE, FALSE, "concept", "concept_id"),
      list(if (is_54) "admitted_from_concept_id" else "admitting_source_concept_id", "INTEGER", FALSE, FALSE, "concept", "concept_id"),
      list(if (is_54) "admitted_from_source_value" else "admitting_source_value", "VARCHAR(50)", FALSE, FALSE, "", ""),
      list(if (is_54) "discharged_to_concept_id" else "discharge_to_concept_id", "INTEGER", FALSE, FALSE, "concept", "concept_id"),
      list(if (is_54) "discharged_to_source_value" else "discharge_to_source_value", "VARCHAR(50)", FALSE, FALSE, "", ""),
      list("preceding_visit_occurrence_id", "BIGINT", FALSE, FALSE, "visit_occurrence", "visit_occurrence_id")
    ), version),
    .rrh_mk_tbl("visit_detail", "clinical", list(
      list("visit_detail_id", "BIGINT", TRUE, TRUE, "", ""),
      list("person_id", "BIGINT", TRUE, FALSE, "person", "person_id"),
      list("visit_detail_concept_id", "INTEGER", TRUE, FALSE, "concept", "concept_id"),
      list("visit_detail_start_date", "DATE", TRUE, FALSE, "", ""),
      list("visit_detail_start_datetime", "TIMESTAMP", FALSE, FALSE, "", ""),
      list("visit_detail_end_date", "DATE", TRUE, FALSE, "", ""),
      list("visit_detail_end_datetime", "TIMESTAMP", FALSE, FALSE, "", ""),
      list("visit_detail_type_concept_id", "INTEGER", TRUE, FALSE, "concept", "concept_id"),
      list("provider_id", "BIGINT", FALSE, FALSE, "provider", "provider_id"),
      list("care_site_id", "BIGINT", FALSE, FALSE, "care_site", "care_site_id"),
      list("visit_detail_source_value", "VARCHAR(50)", FALSE, FALSE, "", ""),
      list("visit_detail_source_concept_id", "INTEGER", FALSE, FALSE, "concept", "concept_id"),
      list("preceding_visit_detail_id", "BIGINT", FALSE, FALSE, "visit_detail", "visit_detail_id"),
      list("visit_occurrence_id", "BIGINT", TRUE, FALSE, "visit_occurrence", "visit_occurrence_id")
    ), version),
    .rrh_mk_tbl("condition_occurrence", "clinical", list(
      list("condition_occurrence_id", "BIGINT", TRUE, TRUE, "", ""),
      list("person_id", "BIGINT", TRUE, FALSE, "person", "person_id"),
      list("condition_concept_id", "INTEGER", TRUE, FALSE, "concept", "concept_id"),
      list("condition_start_date", "DATE", TRUE, FALSE, "", ""),
      list("condition_start_datetime", "TIMESTAMP", FALSE, FALSE, "", ""),
      list("condition_end_date", "DATE", FALSE, FALSE, "", ""),
      list("condition_end_datetime", "TIMESTAMP", FALSE, FALSE, "", ""),
      list("condition_type_concept_id", "INTEGER", TRUE, FALSE, "concept", "concept_id"),
      list("condition_status_concept_id", "INTEGER", FALSE, FALSE, "concept", "concept_id"),
      list("stop_reason", "VARCHAR(20)", FALSE, FALSE, "", ""),
      list("provider_id", "BIGINT", FALSE, FALSE, "provider", "provider_id"),
      list("visit_occurrence_id", "BIGINT", FALSE, FALSE, "visit_occurrence", "visit_occurrence_id"),
      list("visit_detail_id", "BIGINT", FALSE, FALSE, "visit_detail", "visit_detail_id"),
      list("condition_source_value", "VARCHAR(50)", FALSE, FALSE, "", ""),
      list("condition_source_concept_id", "INTEGER", FALSE, FALSE, "concept", "concept_id"),
      list("condition_status_source_value", "VARCHAR(50)", FALSE, FALSE, "", "")
    ), version),
    .rrh_mk_tbl("drug_exposure", "clinical", list(
      list("drug_exposure_id", "BIGINT", TRUE, TRUE, "", ""),
      list("person_id", "BIGINT", TRUE, FALSE, "person", "person_id"),
      list("drug_concept_id", "INTEGER", TRUE, FALSE, "concept", "concept_id"),
      list("drug_exposure_start_date", "DATE", TRUE, FALSE, "", ""),
      list("drug_exposure_start_datetime", "TIMESTAMP", FALSE, FALSE, "", ""),
      list("drug_exposure_end_date", "DATE", is_54, FALSE, "", ""),
      list("drug_exposure_end_datetime", "TIMESTAMP", FALSE, FALSE, "", ""),
      list("verbatim_end_date", "DATE", FALSE, FALSE, "", ""),
      list("drug_type_concept_id", "INTEGER", TRUE, FALSE, "concept", "concept_id"),
      list("stop_reason", "VARCHAR(20)", FALSE, FALSE, "", ""),
      list("refills", "INTEGER", FALSE, FALSE, "", ""),
      list("quantity", "DOUBLE", FALSE, FALSE, "", ""),
      list("days_supply", "INTEGER", FALSE, FALSE, "", ""),
      list("sig", "VARCHAR(2000)", FALSE, FALSE, "", ""),
      list("route_concept_id", "INTEGER", FALSE, FALSE, "concept", "concept_id"),
      list("lot_number", "VARCHAR(50)", FALSE, FALSE, "", ""),
      list("provider_id", "BIGINT", FALSE, FALSE, "provider", "provider_id"),
      list("visit_occurrence_id", "BIGINT", FALSE, FALSE, "visit_occurrence", "visit_occurrence_id"),
      list("visit_detail_id", "BIGINT", FALSE, FALSE, "visit_detail", "visit_detail_id"),
      list("drug_source_value", "VARCHAR(50)", FALSE, FALSE, "", ""),
      list("drug_source_concept_id", "INTEGER", FALSE, FALSE, "concept", "concept_id"),
      list("route_source_value", "VARCHAR(50)", FALSE, FALSE, "", ""),
      list("dose_unit_source_value", "VARCHAR(50)", FALSE, FALSE, "", "")
    ), version),
    .rrh_mk_tbl("procedure_occurrence", "clinical", list(
      list("procedure_occurrence_id", "BIGINT", TRUE, TRUE, "", ""),
      list("person_id", "BIGINT", TRUE, FALSE, "person", "person_id"),
      list("procedure_concept_id", "INTEGER", TRUE, FALSE, "concept", "concept_id"),
      list("procedure_date", "DATE", TRUE, FALSE, "", ""),
      list("procedure_datetime", "TIMESTAMP", FALSE, FALSE, "", ""),
      list("procedure_end_date", "DATE", FALSE, FALSE, "", ""),
      list("procedure_end_datetime", "TIMESTAMP", FALSE, FALSE, "", ""),
      list("procedure_type_concept_id", "INTEGER", TRUE, FALSE, "concept", "concept_id"),
      list("modifier_concept_id", "INTEGER", FALSE, FALSE, "concept", "concept_id"),
      list("quantity", "INTEGER", FALSE, FALSE, "", ""),
      list("provider_id", "BIGINT", FALSE, FALSE, "provider", "provider_id"),
      list("visit_occurrence_id", "BIGINT", FALSE, FALSE, "visit_occurrence", "visit_occurrence_id"),
      list("visit_detail_id", "BIGINT", FALSE, FALSE, "visit_detail", "visit_detail_id"),
      list("procedure_source_value", "VARCHAR(50)", FALSE, FALSE, "", ""),
      list("procedure_source_concept_id", "INTEGER", FALSE, FALSE, "concept", "concept_id"),
      list("modifier_source_value", "VARCHAR(50)", FALSE, FALSE, "", "")
    ), version),
    .rrh_mk_tbl("device_exposure", "clinical", list(
      list("device_exposure_id", "BIGINT", TRUE, TRUE, "", ""),
      list("person_id", "BIGINT", TRUE, FALSE, "person", "person_id"),
      list("device_concept_id", "INTEGER", TRUE, FALSE, "concept", "concept_id"),
      list("device_exposure_start_date", "DATE", TRUE, FALSE, "", ""),
      list("device_exposure_start_datetime", "TIMESTAMP", FALSE, FALSE, "", ""),
      list("device_exposure_end_date", "DATE", FALSE, FALSE, "", ""),
      list("device_exposure_end_datetime", "TIMESTAMP", FALSE, FALSE, "", ""),
      list("device_type_concept_id", "INTEGER", TRUE, FALSE, "concept", "concept_id"),
      list("unique_device_id", "VARCHAR(255)", FALSE, FALSE, "", ""),
      list("production_id", "VARCHAR(255)", FALSE, FALSE, "", ""),
      list("quantity", "INTEGER", FALSE, FALSE, "", ""),
      list("provider_id", "BIGINT", FALSE, FALSE, "provider", "provider_id"),
      list("visit_occurrence_id", "BIGINT", FALSE, FALSE, "visit_occurrence", "visit_occurrence_id"),
      list("visit_detail_id", "BIGINT", FALSE, FALSE, "visit_detail", "visit_detail_id"),
      list("device_source_value", "VARCHAR(50)", FALSE, FALSE, "", ""),
      list("device_source_concept_id", "INTEGER", FALSE, FALSE, "concept", "concept_id"),
      list("unit_concept_id", "INTEGER", FALSE, FALSE, "concept", "concept_id"),
      list("unit_source_value", "VARCHAR(50)", FALSE, FALSE, "", ""),
      list("unit_source_concept_id", "INTEGER", FALSE, FALSE, "concept", "concept_id")
    ), version),
    .rrh_mk_tbl("measurement", "clinical", list(
      list("measurement_id", "BIGINT", TRUE, TRUE, "", ""),
      list("person_id", "BIGINT", TRUE, FALSE, "person", "person_id"),
      list("measurement_concept_id", "INTEGER", TRUE, FALSE, "concept", "concept_id"),
      list("measurement_date", "DATE", TRUE, FALSE, "", ""),
      list("measurement_datetime", "TIMESTAMP", FALSE, FALSE, "", ""),
      list("measurement_time", "VARCHAR(10)", FALSE, FALSE, "", ""),
      list("measurement_type_concept_id", "INTEGER", TRUE, FALSE, "concept", "concept_id"),
      list("operator_concept_id", "INTEGER", FALSE, FALSE, "concept", "concept_id"),
      list("value_as_number", "DOUBLE", FALSE, FALSE, "", ""),
      list("value_as_concept_id", "INTEGER", FALSE, FALSE, "concept", "concept_id"),
      list("unit_concept_id", "INTEGER", FALSE, FALSE, "concept", "concept_id"),
      list("range_low", "DOUBLE", FALSE, FALSE, "", ""),
      list("range_high", "DOUBLE", FALSE, FALSE, "", ""),
      list("provider_id", "BIGINT", FALSE, FALSE, "provider", "provider_id"),
      list("visit_occurrence_id", "BIGINT", FALSE, FALSE, "visit_occurrence", "visit_occurrence_id"),
      list("visit_detail_id", "BIGINT", FALSE, FALSE, "visit_detail", "visit_detail_id"),
      list("measurement_source_value", "VARCHAR(50)", FALSE, FALSE, "", ""),
      list("measurement_source_concept_id", "INTEGER", FALSE, FALSE, "concept", "concept_id"),
      list("unit_source_value", "VARCHAR(50)", FALSE, FALSE, "", ""),
      list("unit_source_concept_id", "INTEGER", FALSE, FALSE, "concept", "concept_id"),
      list("value_source_value", "VARCHAR(50)", FALSE, FALSE, "", "")
    ), version),
    .rrh_mk_tbl("observation", "clinical", list(
      list("observation_id", "BIGINT", TRUE, TRUE, "", ""),
      list("person_id", "BIGINT", TRUE, FALSE, "person", "person_id"),
      list("observation_concept_id", "INTEGER", TRUE, FALSE, "concept", "concept_id"),
      list("observation_date", "DATE", TRUE, FALSE, "", ""),
      list("observation_datetime", "TIMESTAMP", FALSE, FALSE, "", ""),
      list("observation_type_concept_id", "INTEGER", TRUE, FALSE, "concept", "concept_id"),
      list("value_as_number", "DOUBLE", FALSE, FALSE, "", ""),
      list("value_as_string", "VARCHAR(60)", FALSE, FALSE, "", ""),
      list("value_as_concept_id", "INTEGER", FALSE, FALSE, "concept", "concept_id"),
      list("qualifier_concept_id", "INTEGER", FALSE, FALSE, "concept", "concept_id"),
      list("unit_concept_id", "INTEGER", FALSE, FALSE, "concept", "concept_id"),
      list("provider_id", "BIGINT", FALSE, FALSE, "provider", "provider_id"),
      list("visit_occurrence_id", "BIGINT", FALSE, FALSE, "visit_occurrence", "visit_occurrence_id"),
      list("visit_detail_id", "BIGINT", FALSE, FALSE, "visit_detail", "visit_detail_id"),
      list("observation_source_value", "VARCHAR(50)", FALSE, FALSE, "", ""),
      list("observation_source_concept_id", "INTEGER", FALSE, FALSE, "concept", "concept_id"),
      list("unit_source_value", "VARCHAR(50)", FALSE, FALSE, "", ""),
      list("qualifier_source_value", "VARCHAR(50)", FALSE, FALSE, "", ""),
      list("value_source_value", "VARCHAR(50)", FALSE, FALSE, "", "")
    ), version),
    .rrh_mk_tbl("death", "clinical", list(
      list("person_id", "BIGINT", TRUE, TRUE, "person", "person_id"),
      list("death_date", "DATE", TRUE, FALSE, "", ""),
      list("death_datetime", "TIMESTAMP", FALSE, FALSE, "", ""),
      list("death_type_concept_id", "INTEGER", FALSE, FALSE, "concept", "concept_id"),
      list("cause_concept_id", "INTEGER", FALSE, FALSE, "concept", "concept_id"),
      list("cause_source_value", "VARCHAR(50)", FALSE, FALSE, "", ""),
      list("cause_source_concept_id", "INTEGER", FALSE, FALSE, "concept", "concept_id")
    ), version),
    .rrh_mk_tbl("note", "clinical", list(
      list("note_id", "BIGINT", TRUE, TRUE, "", ""),
      list("person_id", "BIGINT", TRUE, FALSE, "person", "person_id"),
      list("note_date", "DATE", TRUE, FALSE, "", ""),
      list("note_datetime", "TIMESTAMP", FALSE, FALSE, "", ""),
      list("note_type_concept_id", "INTEGER", TRUE, FALSE, "concept", "concept_id"),
      list("note_class_concept_id", "INTEGER", TRUE, FALSE, "concept", "concept_id"),
      list("note_title", "VARCHAR(250)", FALSE, FALSE, "", ""),
      list("note_text", "VARCHAR(2000)", TRUE, FALSE, "", ""),
      list("encoding_concept_id", "INTEGER", TRUE, FALSE, "concept", "concept_id"),
      list("language_concept_id", "INTEGER", TRUE, FALSE, "concept", "concept_id"),
      list("provider_id", "BIGINT", FALSE, FALSE, "provider", "provider_id"),
      list("visit_occurrence_id", "BIGINT", FALSE, FALSE, "visit_occurrence", "visit_occurrence_id"),
      list("visit_detail_id", "BIGINT", FALSE, FALSE, "visit_detail", "visit_detail_id"),
      list("note_source_value", "VARCHAR(50)", FALSE, FALSE, "", "")
    ), version),
    .rrh_mk_tbl("payer_plan_period", "health_economics", list(
      list("payer_plan_period_id", "BIGINT", TRUE, TRUE, "", ""),
      list("person_id", "BIGINT", TRUE, FALSE, "person", "person_id"),
      list("payer_plan_period_start_date", "DATE", TRUE, FALSE, "", ""),
      list("payer_plan_period_end_date", "DATE", TRUE, FALSE, "", ""),
      list("payer_concept_id", "INTEGER", FALSE, FALSE, "concept", "concept_id"),
      list("payer_source_value", "VARCHAR(50)", FALSE, FALSE, "", ""),
      list("plan_concept_id", "INTEGER", FALSE, FALSE, "concept", "concept_id"),
      list("plan_source_value", "VARCHAR(50)", FALSE, FALSE, "", ""),
      list("sponsor_source_value", "VARCHAR(50)", FALSE, FALSE, "", ""),
      list("stop_reason_source_value", "VARCHAR(50)", FALSE, FALSE, "", "")
    ), version),
    .rrh_mk_tbl("cost", "health_economics", list(
      list("cost_id", "BIGINT", TRUE, TRUE, "", ""),
      list("cost_event_id", "BIGINT", TRUE, FALSE, "", ""),
      list("cost_domain_id", "VARCHAR(20)", TRUE, FALSE, "", ""),
      list("cost_type_concept_id", "INTEGER", TRUE, FALSE, "concept", "concept_id"),
      list("currency_concept_id", "INTEGER", FALSE, FALSE, "concept", "concept_id"),
      list("total_charge", "DOUBLE", FALSE, FALSE, "", ""),
      list("total_cost", "DOUBLE", FALSE, FALSE, "", ""),
      list("total_paid", "DOUBLE", FALSE, FALSE, "", ""),
      list("payer_plan_period_id", "BIGINT", FALSE, FALSE, "payer_plan_period", "payer_plan_period_id")
    ), version),
    .rrh_mk_tbl("drug_era", "derived", list(
      list("drug_era_id", "BIGINT", TRUE, TRUE, "", ""),
      list("person_id", "BIGINT", TRUE, FALSE, "person", "person_id"),
      list("drug_concept_id", "INTEGER", TRUE, FALSE, "concept", "concept_id"),
      list("drug_era_start_date", "DATE", TRUE, FALSE, "", ""),
      list("drug_era_end_date", "DATE", TRUE, FALSE, "", ""),
      list("drug_exposure_count", "INTEGER", FALSE, FALSE, "", ""),
      list("gap_days", "INTEGER", FALSE, FALSE, "", "")
    ), version),
    .rrh_mk_tbl("condition_era", "derived", list(
      list("condition_era_id", "BIGINT", TRUE, TRUE, "", ""),
      list("person_id", "BIGINT", TRUE, FALSE, "person", "person_id"),
      list("condition_concept_id", "INTEGER", TRUE, FALSE, "concept", "concept_id"),
      list("condition_era_start_date", "DATE", TRUE, FALSE, "", ""),
      list("condition_era_end_date", "DATE", TRUE, FALSE, "", ""),
      list("condition_occurrence_count", "INTEGER", FALSE, FALSE, "", "")
    ), version),
    .rrh_mk_tbl("cdm_source", "metadata", list(
      list("cdm_source_name", "VARCHAR(255)", TRUE, FALSE, "", ""),
      list("cdm_source_abbreviation", "VARCHAR(25)", TRUE, FALSE, "", ""),
      list("cdm_holder", "VARCHAR(255)", TRUE, FALSE, "", ""),
      list("source_description", "VARCHAR(2000)", FALSE, FALSE, "", ""),
      list("source_documentation_reference", "VARCHAR(255)", FALSE, FALSE, "", ""),
      list("cdm_etl_reference", "VARCHAR(255)", FALSE, FALSE, "", ""),
      list("source_release_date", "DATE", TRUE, FALSE, "", ""),
      list("cdm_release_date", "DATE", TRUE, FALSE, "", ""),
      list("cdm_version", "VARCHAR(10)", FALSE, FALSE, "", ""),
      list("cdm_version_concept_id", "INTEGER", is_54, FALSE, "concept", "concept_id"),
      list("vocabulary_version", "VARCHAR(20)", TRUE, FALSE, "", "")
    ), version)
  )

  if (isTRUE(include_mi_cdm)) {
    tbls <- c(tbls, list(
      .rrh_mk_tbl("image_occurrence", "mi_cdm", list(
        list("image_occurrence_id", "BIGINT", TRUE, TRUE, "", ""),
        list("person_id", "BIGINT", TRUE, FALSE, "person", "person_id"),
        list("procedure_occurrence_id", "BIGINT", FALSE, FALSE, "procedure_occurrence", "procedure_occurrence_id"),
        list("visit_occurrence_id", "BIGINT", FALSE, FALSE, "visit_occurrence", "visit_occurrence_id"),
        list("anatomic_site_concept_id", "INTEGER", FALSE, FALSE, "concept", "concept_id"),
        list("modality_concept_id", "INTEGER", TRUE, FALSE, "concept", "concept_id"),
        list("image_occurrence_date", "DATE", TRUE, FALSE, "", ""),
        list("image_study_uid", "VARCHAR(255)", TRUE, FALSE, "", ""),
        list("image_series_uid", "VARCHAR(255)", FALSE, FALSE, "", ""),
        list("local_path", "VARCHAR(500)", FALSE, FALSE, "", "")
      ), "mi_cdm"),
      .rrh_mk_tbl("image_feature", "mi_cdm", list(
        list("image_feature_id", "BIGINT", TRUE, TRUE, "", ""),
        list("person_id", "BIGINT", TRUE, FALSE, "person", "person_id"),
        list("image_occurrence_id", "BIGINT", TRUE, FALSE, "image_occurrence", "image_occurrence_id"),
        list("image_feature_event_field_concept_id", "INTEGER", FALSE, FALSE, "concept", "concept_id"),
        list("image_feature_event_id", "BIGINT", FALSE, FALSE, "", ""),
        list("image_feature_concept_id", "INTEGER", TRUE, FALSE, "concept", "concept_id"),
        list("image_feature_type_concept_id", "INTEGER", TRUE, FALSE, "concept", "concept_id"),
        list("image_finding_concept_id", "INTEGER", FALSE, FALSE, "concept", "concept_id"),
        list("image_finding_number", "DOUBLE", FALSE, FALSE, "", ""),
        list("image_feature_source_value", "VARCHAR(100)", FALSE, FALSE, "", "")
      ), "mi_cdm")
    ))
  }

  if (isTRUE(include_stem)) {
    tbls <- c(tbls, list(
      .rrh_mk_tbl("stem_table", "stem", list(
        list("domain_id", "VARCHAR(20)", TRUE, FALSE, "", ""),
        list("person_id", "BIGINT", TRUE, FALSE, "person", "person_id"),
        list("visit_occurrence_id", "BIGINT", FALSE, FALSE, "visit_occurrence", "visit_occurrence_id"),
        list("visit_detail_id", "BIGINT", FALSE, FALSE, "visit_detail", "visit_detail_id"),
        list("provider_id", "BIGINT", FALSE, FALSE, "provider", "provider_id"),
        list("id", "BIGINT", TRUE, TRUE, "", ""),
        list("concept_id", "INTEGER", TRUE, FALSE, "concept", "concept_id"),
        list("source_value", "VARCHAR(50)", FALSE, FALSE, "", ""),
        list("source_concept_id", "INTEGER", FALSE, FALSE, "concept", "concept_id"),
        list("type_concept_id", "INTEGER", TRUE, FALSE, "concept", "concept_id"),
        list("start_date", "DATE", TRUE, FALSE, "", ""),
        list("start_datetime", "TIMESTAMP", FALSE, FALSE, "", ""),
        list("end_date", "DATE", FALSE, FALSE, "", ""),
        list("end_datetime", "TIMESTAMP", FALSE, FALSE, "", ""),
        list("verbatim_end_date", "DATE", FALSE, FALSE, "", ""),
        list("days_supply", "INTEGER", FALSE, FALSE, "", ""),
        list("dose_unit_source_value", "VARCHAR(50)", FALSE, FALSE, "", ""),
        list("modifier_concept_id", "INTEGER", FALSE, FALSE, "concept", "concept_id"),
        list("modifier_source_value", "VARCHAR(50)", FALSE, FALSE, "", ""),
        list("quantity", "DOUBLE", FALSE, FALSE, "", ""),
        list("range_high", "DOUBLE", FALSE, FALSE, "", ""),
        list("range_low", "DOUBLE", FALSE, FALSE, "", ""),
        list("refills", "INTEGER", FALSE, FALSE, "", ""),
        list("route_concept_id", "INTEGER", FALSE, FALSE, "concept", "concept_id"),
        list("route_source_value", "VARCHAR(50)", FALSE, FALSE, "", ""),
        list("sig", "VARCHAR(2000)", FALSE, FALSE, "", ""),
        list("stop_reason", "VARCHAR(20)", FALSE, FALSE, "", ""),
        list("unique_device_id", "VARCHAR(255)", FALSE, FALSE, "", ""),
        list("unit_concept_id", "INTEGER", FALSE, FALSE, "concept", "concept_id"),
        list("unit_source_value", "VARCHAR(50)", FALSE, FALSE, "", ""),
        list("value_as_concept_id", "INTEGER", FALSE, FALSE, "concept", "concept_id"),
        list("value_as_number", "DOUBLE", FALSE, FALSE, "", ""),
        list("value_as_string", "VARCHAR(60)", FALSE, FALSE, "", ""),
        list("value_source_value", "VARCHAR(50)", FALSE, FALSE, "", "")
      ), "stem")
    ))
  }

  do.call(rbind, tbls)
}

#' Retrieve Bundled OMOP CDM, MI-CDM, Stem, or Custom Target Schemas
#'
#' Provides pure-R structural definitions (tables, column data types, `NOT NULL`
#' requirements, primary keys, and foreign-key edges) for OMOP CDM v5.4, v5.3,
#' Medical Imaging CDM (`mi_cdm`), Stem Table (`stem`), or custom CSV target
#' definitions matching the Rabbit-in-a-Hat custom schema layout.
#'
#' @param version Character scalar selecting `"5.4"` (default, includes core
#'   CDM v5.4 + optional MI-CDM and Stem extensions via `include_mi_cdm` /
#'   `include_stem`), `"5.3"`, `"mi_cdm"`, `"stem"`, or `"custom"`.
#' @param custom_csv Optional path or data.frame defining custom target tables
#'   with columns `table_name`, `column_name`, `data_type`, and optional
#'   `is_required`, `is_primary_key`, `fk_table`, `fk_column` (also accepts
#'   OHDSI `TABLE_NAME`, `COLUMN_NAME`, `IS_REQUIRED`, `CDT` / `DATA_TYPE`).
#' @param include_mi_cdm Logical; include OHDSI Medical Imaging CDM tables
#'   (`image_occurrence`, `image_feature`). Default `TRUE`.
#' @param include_stem Logical; include the intermediate `stem_table` routing
#'   definition. Default `TRUE`.
#' @return An object of class `rrh_cdm_schema` containing `version`, `fields`,
#'   `tables`, and `foreign_keys`.
#' @examples
#' cdm <- rrh_cdm_schema("5.4")
#' print(cdm)
#' head(cdm$tables)
#' @export
rrh_cdm_schema <- function(
  version = c("5.4", "5.3", "mi_cdm", "stem", "custom"),
  custom_csv = NULL,
  include_mi_cdm = TRUE,
  include_stem = TRUE
) {
  version <- match.arg(version)
  if (identical(version, "custom") || !is.null(custom_csv)) {
    if (is.null(custom_csv)) {
      stop("custom_csv must be supplied when version = 'custom'.", call. = FALSE)
    }
    raw_df <- if (is.character(custom_csv)) {
      utils::read.csv(custom_csv, stringsAsFactors = FALSE, check.names = FALSE)
    } else {
      as.data.frame(custom_csv, stringsAsFactors = FALSE)
    }
    names(raw_df) <- tolower(names(raw_df))
    if (!("column_name" %in% names(raw_df)) && ("field_name" %in% names(raw_df))) {
      raw_df$column_name <- raw_df$field_name
    }
    if (!("data_type" %in% names(raw_df)) && ("type" %in% names(raw_df))) {
      raw_df$data_type <- raw_df$type
    }
    if (!all(c("table_name", "column_name") %in% names(raw_df))) {
      stop("custom_csv must contain table_name and column_name (or field_name).", call. = FALSE)
    }
    if (!("data_type" %in% names(raw_df))) raw_df$data_type <- "VARCHAR(255)"
    if (!("is_required" %in% names(raw_df))) raw_df$is_required <- FALSE
    if (!("is_primary_key" %in% names(raw_df))) raw_df$is_primary_key <- FALSE
    if (!("fk_table" %in% names(raw_df))) raw_df$fk_table <- ""
    if (!("fk_column" %in% names(raw_df))) raw_df$fk_column <- ""
    req_lgl <- tolower(as.character(raw_df$is_required)) %in% c("true", "t", "1", "yes", "y")
    pk_lgl <- tolower(as.character(raw_df$is_primary_key)) %in% c("true", "t", "1", "yes", "y")
    fields <- data.frame(
      table_name = tolower(as.character(raw_df$table_name)),
      column_name = tolower(as.character(raw_df$column_name)),
      data_type = toupper(as.character(raw_df$data_type)),
      is_required = req_lgl,
      is_primary_key = pk_lgl,
      fk_table = tolower(as.character(ifelse(is.na(raw_df$fk_table), "", raw_df$fk_table))),
      fk_column = tolower(as.character(ifelse(is.na(raw_df$fk_column), "", raw_df$fk_column))),
      cdm_group = rep("custom", nrow(raw_df)),
      schema_version = rep("custom", nrow(raw_df)),
      stringsAsFactors = FALSE
    )
    out_ver <- "custom"
  } else if (identical(version, "mi_cdm")) {
    fields <- .rrh_core_cdm_fields("5.4", include_mi_cdm = TRUE, include_stem = FALSE)
    fields <- fields[fields$table_name %in% c("person", "visit_occurrence", "procedure_occurrence", "image_occurrence", "image_feature"), , drop = FALSE]
    out_ver <- "mi_cdm"
  } else if (identical(version, "stem")) {
    fields <- .rrh_core_cdm_fields("5.4", include_mi_cdm = FALSE, include_stem = TRUE)
    fields <- fields[fields$table_name %in% c("person", "visit_occurrence", "visit_detail", "provider", "stem_table"), , drop = FALSE]
    out_ver <- "stem"
  } else {
    fields <- .rrh_core_cdm_fields(version, include_mi_cdm = include_mi_cdm, include_stem = include_stem)
    out_ver <- version
  }

  rownames(fields) <- NULL
  fk <- fields[nzchar(fields$fk_table) & fields$fk_table != "concept", c("table_name", "column_name", "fk_table", "fk_column"), drop = FALSE]
  fk <- fk[fk$table_name != fk$fk_table, , drop = FALSE]
  rownames(fk) <- NULL

  tbl_names <- unique(fields$table_name)
  tbl_df <- data.frame(
    table_name = tbl_names,
    cdm_group = vapply(tbl_names, function(tn) fields$cdm_group[fields$table_name == tn][[1L]], character(1L)),
    n_columns = vapply(tbl_names, function(tn) sum(fields$table_name == tn), integer(1L)),
    n_required = vapply(tbl_names, function(tn) sum(fields$table_name == tn & fields$is_required), integer(1L)),
    stringsAsFactors = FALSE
  )

  structure(
    list(
      version = out_ver,
      fields = fields,
      tables = tbl_df,
      foreign_keys = fk
    ),
    class = "rrh_cdm_schema"
  )
}

#' Self-Contained Demo EHR Dataset and OMOP CDM v5.4 Specification
#'
#' Returns a small, privacy-safe synthetic EHR source database (`patients`,
#' `encounters`, `conditions`, `drugs`, `imaging_studies`) paired with a complete
#' `rrh_etl_spec` targeting OMOP CDM v5.4 and MI-CDM, suitable for examples,
#' tests, and vignettes without external files.
#'
#' @return A named list containing `spec` (an `rrh_etl_spec` object),
#'   `source_data` (named list of data frames), and `stcm` (a sample
#'   `SOURCE_TO_CONCEPT_MAP` data frame).
#' @examples
#' demo <- rrh_demo_spec()
#' print(demo$spec)
#' dr <- rrh_dry_run(demo$spec, demo$source_data, stcm = demo$stcm)
#' print(dr)
#' @export
rrh_demo_spec <- function() {
  patients <- data.frame(
    patient_id = c("1001", "1002", "1003"),
    gender_code = c("M", "F", "F"),
    birth_date = c("1978-04-12", "1985-09-23", "1964-11-05"),
    race_code = c("ASIAN", "WHITE", "ASIAN"),
    ethnicity_code = c("NOT_HISPANIC", "NOT_HISPANIC", "HISPANIC"),
    stringsAsFactors = FALSE
  )
  encounters <- data.frame(
    encounter_id = c("2001", "2002", "2003"),
    patient_id = c("1001", "1002", "1003"),
    visit_class = c("outpatient", "inpatient", "outpatient"),
    start_date = c("2024-01-10", "2024-02-14", "2024-03-01"),
    stop_date = c("2024-01-10", "2024-02-18", "2024-03-01"),
    stringsAsFactors = FALSE
  )
  conditions <- data.frame(
    dx_id = c("3001", "3002", "3003"),
    patient_id = c("1001", "1001", "1002"),
    encounter_id = c("2001", "2001", "2002"),
    dx_code = c("I10", "E11.9", "J45.9"),
    dx_date = c("2024-01-10", "2024-01-10", "2024-02-15"),
    stringsAsFactors = FALSE
  )
  drugs <- data.frame(
    rx_id = c("4001", "4002"),
    patient_id = c("1001", "1002"),
    encounter_id = c("2001", "2002"),
    rx_code = c("PARA500", "SALB100"),
    rx_start_date = c("2024-01-10", "2024-02-15"),
    rx_end_date = c("2024-01-24", "2024-02-22"),
    days_supply = c(14L, 7L),
    stringsAsFactors = FALSE
  )
  imaging_studies <- data.frame(
    study_id = c("5001", "5002"),
    patient_id = c("1001", "1003"),
    encounter_id = c("2001", "2003"),
    study_date = c("2024-01-10", "2024-03-01"),
    modality = c("DX", "CT"),
    study_uid = c("1.2.840.10008.5.1", "1.2.840.10008.5.2"),
    stringsAsFactors = FALSE
  )

  source_data <- list(
    patients = patients,
    encounters = encounters,
    conditions = conditions,
    drugs = drugs,
    imaging_studies = imaging_studies
  )

  stcm <- data.frame(
    source_code = c("I10", "E11.9", "J45.9", "PARA500", "SALB100", "DX", "CT"),
    source_vocabulary_id = c("LOCAL_DX", "LOCAL_DX", "LOCAL_DX", "LOCAL_RX", "LOCAL_RX", "LOCAL_MOD", "LOCAL_MOD"),
    target_concept_id = c(320128L, 201826L, 317009L, 1125315L, 1154343L, 4058286L, 4300757L),
    target_vocabulary_id = c("SNOMED", "SNOMED", "SNOMED", "RxNorm", "RxNorm", "SNOMED", "SNOMED"),
    stringsAsFactors = FALSE
  )

  src_schema <- .rrh_schema_from_data_list(source_data)
  spec <- rrh_new_spec(
    name = "demo_ehr_to_omop",
    cdm_version = "5.4",
    source_schema = src_schema
  )
  spec <- rrh_attach_vocab_mappings(spec, stcm)

  spec <- rrh_add_table_mapping(
    spec, "patients", "person",
    logic = "Map each synthetic patient to a single OMOP person row",
    completed = TRUE
  )
  spec <- rrh_add_field_mapping(spec, "patients", "person", "patient_id", "person_id", "CAST(src.patient_id AS BIGINT)")
  spec <- rrh_add_field_mapping(spec, "patients", "person", "gender_code", "gender_concept_id", "CASE WHEN UPPER(src.gender_code) = 'M' THEN 8507 WHEN UPPER(src.gender_code) = 'F' THEN 8532 ELSE 0 END")
  spec <- rrh_add_field_mapping(spec, "patients", "person", "birth_date", "year_of_birth", "EXTRACT(YEAR FROM CAST(src.birth_date AS DATE))")
  spec <- rrh_add_field_mapping(spec, "patients", "person", "birth_date", "month_of_birth", "EXTRACT(MONTH FROM CAST(src.birth_date AS DATE))")
  spec <- rrh_add_field_mapping(spec, "patients", "person", "birth_date", "day_of_birth", "EXTRACT(DAY FROM CAST(src.birth_date AS DATE))")
  spec <- rrh_add_field_mapping(spec, "patients", "person", "race_code", "race_concept_id", "CASE WHEN UPPER(src.race_code) = 'ASIAN' THEN 8515 WHEN UPPER(src.race_code) = 'WHITE' THEN 8527 ELSE 0 END")
  spec <- rrh_add_field_mapping(spec, "patients", "person", "ethnicity_code", "ethnicity_concept_id", "CASE WHEN UPPER(src.ethnicity_code) = 'HISPANIC' THEN 38003563 ELSE 38003564 END")
  spec <- rrh_add_field_mapping(spec, "patients", "person", "gender_code", "gender_source_value", "src.gender_code")

  spec <- rrh_add_table_mapping(spec, "encounters", "visit_occurrence", logic = "Map encounters to OMOP visits", completed = TRUE)
  spec <- rrh_add_field_mapping(spec, "encounters", "visit_occurrence", "encounter_id", "visit_occurrence_id", "CAST(src.encounter_id AS BIGINT)")
  spec <- rrh_add_field_mapping(spec, "encounters", "visit_occurrence", "patient_id", "person_id", "CAST(src.patient_id AS BIGINT)")
  spec <- rrh_add_field_mapping(spec, "encounters", "visit_occurrence", "visit_class", "visit_concept_id", "CASE WHEN LOWER(src.visit_class) = 'inpatient' THEN 9201 ELSE 9202 END")
  spec <- rrh_add_field_mapping(spec, "encounters", "visit_occurrence", "start_date", "visit_start_date", "CAST(src.start_date AS DATE)")
  spec <- rrh_add_field_mapping(spec, "encounters", "visit_occurrence", "stop_date", "visit_end_date", "CAST(src.stop_date AS DATE)")
  spec <- rrh_add_field_mapping(spec, "encounters", "visit_occurrence", "", "visit_type_concept_id", "32817")
  spec <- rrh_add_field_mapping(spec, "encounters", "visit_occurrence", "visit_class", "visit_source_value", "src.visit_class")

  spec <- rrh_add_table_mapping(
    spec, "conditions", "condition_occurrence",
    logic = "Resolve diagnosis codes via LOCAL_DX crosswalk",
    source_vocabulary_id = "LOCAL_DX",
    stcm_join_column = "dx_code",
    completed = TRUE
  )
  spec <- rrh_add_field_mapping(spec, "conditions", "condition_occurrence", "dx_id", "condition_occurrence_id", "CAST(src.dx_id AS BIGINT)")
  spec <- rrh_add_field_mapping(spec, "conditions", "condition_occurrence", "patient_id", "person_id", "CAST(src.patient_id AS BIGINT)")
  spec <- rrh_add_field_mapping(spec, "conditions", "condition_occurrence", "encounter_id", "visit_occurrence_id", "CAST(src.encounter_id AS BIGINT)")
  spec <- rrh_add_field_mapping(spec, "conditions", "condition_occurrence", "dx_code", "condition_concept_id", "COALESCE(stcm.target_concept_id, 0)")
  spec <- rrh_add_field_mapping(spec, "conditions", "condition_occurrence", "dx_date", "condition_start_date", "CAST(src.dx_date AS DATE)")
  spec <- rrh_add_field_mapping(spec, "conditions", "condition_occurrence", "", "condition_type_concept_id", "32817")
  spec <- rrh_add_field_mapping(spec, "conditions", "condition_occurrence", "dx_code", "condition_source_value", "src.dx_code")

  spec <- rrh_add_table_mapping(
    spec, "drugs", "drug_exposure",
    logic = "Resolve drug codes via LOCAL_RX crosswalk",
    source_vocabulary_id = "LOCAL_RX",
    stcm_join_column = "rx_code",
    completed = TRUE
  )
  spec <- rrh_add_field_mapping(spec, "drugs", "drug_exposure", "rx_id", "drug_exposure_id", "CAST(src.rx_id AS BIGINT)")
  spec <- rrh_add_field_mapping(spec, "drugs", "drug_exposure", "patient_id", "person_id", "CAST(src.patient_id AS BIGINT)")
  spec <- rrh_add_field_mapping(spec, "drugs", "drug_exposure", "encounter_id", "visit_occurrence_id", "CAST(src.encounter_id AS BIGINT)")
  spec <- rrh_add_field_mapping(spec, "drugs", "drug_exposure", "rx_code", "drug_concept_id", "COALESCE(stcm.target_concept_id, 0)")
  spec <- rrh_add_field_mapping(spec, "drugs", "drug_exposure", "rx_start_date", "drug_exposure_start_date", "CAST(src.rx_start_date AS DATE)")
  spec <- rrh_add_field_mapping(spec, "drugs", "drug_exposure", "rx_end_date", "drug_exposure_end_date", "CAST(src.rx_end_date AS DATE)")
  spec <- rrh_add_field_mapping(spec, "drugs", "drug_exposure", "days_supply", "days_supply", "CAST(src.days_supply AS INTEGER)")
  spec <- rrh_add_field_mapping(spec, "drugs", "drug_exposure", "", "drug_type_concept_id", "32817")
  spec <- rrh_add_field_mapping(spec, "drugs", "drug_exposure", "rx_code", "drug_source_value", "src.rx_code")

  spec <- rrh_add_table_mapping(
    spec, "imaging_studies", "image_occurrence",
    logic = "Populate MI-CDM image_occurrence from DICOM study metadata",
    source_vocabulary_id = "LOCAL_MOD",
    stcm_join_column = "modality",
    completed = TRUE
  )
  spec <- rrh_add_field_mapping(spec, "imaging_studies", "image_occurrence", "study_id", "image_occurrence_id", "CAST(src.study_id AS BIGINT)")
  spec <- rrh_add_field_mapping(spec, "imaging_studies", "image_occurrence", "patient_id", "person_id", "CAST(src.patient_id AS BIGINT)")
  spec <- rrh_add_field_mapping(spec, "imaging_studies", "image_occurrence", "encounter_id", "visit_occurrence_id", "CAST(src.encounter_id AS BIGINT)")
  spec <- rrh_add_field_mapping(spec, "imaging_studies", "image_occurrence", "modality", "modality_concept_id", "COALESCE(stcm.target_concept_id, 0)")
  spec <- rrh_add_field_mapping(spec, "imaging_studies", "image_occurrence", "study_date", "image_occurrence_date", "CAST(src.study_date AS DATE)")
  spec <- rrh_add_field_mapping(spec, "imaging_studies", "image_occurrence", "study_uid", "image_study_uid", "CAST(src.study_uid AS VARCHAR)")

  list(spec = spec, source_data = source_data, stcm = stcm)
}
