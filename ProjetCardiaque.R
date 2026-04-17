required_packages <- c(
  "dplyr", "ggplot2", "tidyr", "car", "lmtest", "ResourceSelection", "pROC", "caret"
)

missing_packages <- required_packages[!vapply(required_packages, requireNamespace, logical(1), quietly = TRUE)]
if (length(missing_packages) > 0) {
  stop(
    paste0(
      "Packages manquants: ",
      paste(missing_packages, collapse = ", "),
      "\nInstalle-les avec install.packages(c(...)) puis relance le script."
    )
  )
}

suppressPackageStartupMessages({
  library(dplyr)
  library(ggplot2)
  library(tidyr)
  library(car)
  library(lmtest)
  library(ResourceSelection)
  library(pROC)
  library(caret)
})

set.seed(42)

get_project_dir <- function() {
  args <- commandArgs(trailingOnly = FALSE)
  file_flag <- "--file="
  file_arg <- args[startsWith(args, file_flag)]

  if (length(file_arg) > 0) {
    return(dirname(normalizePath(sub(file_flag, "", file_arg[1]))))
  }

  return(getwd())
}

project_dir <- get_project_dir()
data_path <- file.path(project_dir, "heart_cleveland_upload.csv")
results_dir <- file.path(project_dir, "results")
plots_dir <- file.path(results_dir, "plots")

if (!file.exists(data_path)) {
  stop("Fichier introuvable: heart_cleveland_upload.csv. Lance le script depuis la racine du projet.")
}

dir.create(results_dir, showWarnings = FALSE)
dir.create(plots_dir, showWarnings = FALSE)

heart_data <- read.csv(data_path)

cat("=== Apercu du jeu de donnees ===\n")
str(heart_data)
cat("\nPremieres lignes:\n")
print(head(heart_data))

cat("\n=== Statistiques descriptives ===\n")
print(summary(heart_data))

missing_values <- colSums(is.na(heart_data))
cat("\nValeurs manquantes par variable:\n")
print(missing_values)

heart_data_imputed <- heart_data
vars_with_missing <- names(missing_values[missing_values > 0])

if (length(vars_with_missing) > 0) {
  for (var in vars_with_missing) {
    heart_data_imputed[[var]][is.na(heart_data_imputed[[var]])] <- median(heart_data_imputed[[var]], na.rm = TRUE)
  }
}

cat("\nValeurs manquantes apres traitement:\n")
print(colSums(is.na(heart_data_imputed)))

heart_data_imputed <- heart_data_imputed %>%
  mutate(
    condition_factor = factor(condition, levels = c(0, 1), labels = c("No", "Yes")),
    sex_factor = factor(sex, levels = c(0, 1), labels = c("Female", "Male"))
  )

desc_summary <- capture.output(summary(heart_data_imputed))
writeLines(desc_summary, con = file.path(results_dir, "descriptive_summary.txt"))

plot_condition <- ggplot(heart_data_imputed, aes(x = condition_factor, fill = condition_factor)) +
  geom_bar() +
  labs(
    title = "Distribution de la maladie cardiaque",
    x = "Presence de maladie cardiaque",
    y = "Nombre de patients",
    fill = "Condition"
  ) +
  theme_minimal()
ggsave(file.path(plots_dir, "01_condition_distribution.png"), plot_condition, width = 7, height = 5, dpi = 300)

percentage_heart_disease <- mean(heart_data_imputed$condition == 1) * 100
cat(sprintf("\nPourcentage de cas positifs: %.2f%%\n", percentage_heart_disease))

plot_age <- ggplot(heart_data_imputed, aes(x = age, fill = condition_factor)) +
  geom_histogram(binwidth = 5, position = "identity", alpha = 0.6) +
  labs(title = "Age selon la condition", x = "Age", y = "Frequence", fill = "Condition") +
  theme_minimal()
ggsave(file.path(plots_dir, "02_age_distribution.png"), plot_age, width = 7, height = 5, dpi = 300)

plot_sex <- ggplot(heart_data_imputed, aes(x = sex_factor, fill = condition_factor)) +
  geom_bar(position = "dodge", alpha = 0.7) +
  labs(title = "Sexe selon la condition", x = "Sexe", y = "Frequence", fill = "Condition") +
  theme_minimal()
ggsave(file.path(plots_dir, "03_sex_distribution.png"), plot_sex, width = 7, height = 5, dpi = 300)

plot_trestbps <- ggplot(heart_data_imputed, aes(x = trestbps, fill = condition_factor)) +
  geom_histogram(binwidth = 5, position = "identity", alpha = 0.6) +
  labs(title = "Pression arterielle selon la condition", x = "trestbps", y = "Frequence", fill = "Condition") +
  theme_minimal()
ggsave(file.path(plots_dir, "04_trestbps_distribution.png"), plot_trestbps, width = 7, height = 5, dpi = 300)

plot_chol <- ggplot(heart_data_imputed, aes(x = chol, fill = condition_factor)) +
  geom_histogram(binwidth = 10, position = "identity", alpha = 0.6) +
  labs(title = "Cholesterol selon la condition", x = "chol", y = "Frequence", fill = "Condition") +
  theme_minimal()
ggsave(file.path(plots_dir, "05_chol_distribution.png"), plot_chol, width = 7, height = 5, dpi = 300)

long_data <- heart_data_imputed %>%
  select(-condition_factor, -sex_factor) %>%
  pivot_longer(cols = -condition, names_to = "variable", values_to = "value")

plot_density <- ggplot(long_data, aes(x = value, fill = factor(condition))) +
  geom_density(alpha = 0.5) +
  facet_wrap(~variable, scales = "free") +
  labs(title = "Densites des variables explicatives", fill = "condition") +
  theme_minimal()
ggsave(file.path(plots_dir, "06_all_feature_densities.png"), plot_density, width = 12, height = 9, dpi = 300)

cat("\n=== Tests statistiques ===\n")

# 1) ANOVA sur variable continue selon la condition (interpretation exploratoire)
anova_age <- aov(age ~ condition_factor, data = heart_data_imputed)
anova_age_summary <- summary(anova_age)
cat("\nANOVA age ~ condition:\n")
print(anova_age_summary)

# 2) Test de Wald sur un modele logistique de base
base_formula <- condition ~ age + sex + ca + chol + restecg + fbs
base_model <- glm(base_formula, data = heart_data_imputed, family = binomial(link = "logit"))
base_model_summary <- summary(base_model)

wald_table <- as.data.frame(base_model_summary$coefficients)
wald_table$Variable <- rownames(wald_table)
wald_table$Wald_Chi2 <- (wald_table$Estimate / wald_table$`Std. Error`)^2
wald_table <- wald_table %>%
  select(Variable, Estimate, `Std. Error`, `z value`, `Pr(>|z|)`, Wald_Chi2)

cat("\nTable de Wald:\n")
print(wald_table)

# 3) Khi-deux global via test du rapport de vraisemblance
null_model <- glm(condition ~ 1, data = heart_data_imputed, family = binomial)
global_lr_test <- anova(null_model, base_model, test = "Chisq")
cat("\nTest de Khi-deux global (LR):\n")
print(global_lr_test)

# 4) Test Wald generalise / test partiel avec interaction age:sex
interaction_model <- glm(condition ~ cp + trestbps + chol + age * sex, data = heart_data_imputed, family = binomial)
reduced_interaction_model <- glm(condition ~ cp + trestbps + chol + age + sex, data = heart_data_imputed, family = binomial)
partial_lr_interaction <- anova(reduced_interaction_model, interaction_model, test = "Chisq")
partial_wald_interaction <- car::Anova(interaction_model, type = "II")

cat("\nTest partiel (LR) pour interaction age:sex:\n")
print(partial_lr_interaction)
cat("\nTest Wald generalise (type II):\n")
print(partial_wald_interaction)

backward_elimination <- function(model, alpha = 0.05, protect_terms = "(Intercept)") {
  current_model <- model

  repeat {
    coef_table <- summary(current_model)$coefficients
    p_values <- coef_table[, "Pr(>|z|)"]

    keep <- !(names(p_values) %in% protect_terms)
    candidate_p <- p_values[keep]

    if (length(candidate_p) == 0 || all(is.na(candidate_p))) {
      break
    }

    worst_name <- names(candidate_p)[which.max(candidate_p)]
    worst_p <- candidate_p[worst_name]

    if (is.na(worst_p) || worst_p <= alpha) {
      break
    }

    # Pour gerer les facteurs (ex: cp1, cp2), on retire le terme parent
    term_labels <- attr(terms(current_model), "term.labels")
    matching_term <- term_labels[vapply(term_labels, function(term) grepl(term, worst_name, fixed = TRUE), logical(1))]

    if (length(matching_term) == 0) {
      matching_term <- worst_name
    } else {
      matching_term <- matching_term[1]
    }

    message(sprintf("Suppression: %s (p=%.4f)", matching_term, worst_p))
    current_model <- update(current_model, as.formula(paste(". ~ . -", matching_term)))
  }

  current_model
}

full_model <- glm(
  condition ~ age + sex + cp + trestbps + chol + fbs + restecg + thalach + exang + oldpeak + slope + ca + thal,
  data = heart_data_imputed,
  family = binomial
)

selected_model <- backward_elimination(full_model, alpha = 0.05)

cat("\n=== Modele apres selection descendante (sans step()) ===\n")
print(summary(selected_model))

predicted_values <- predict(selected_model, type = "response")
predicted_classes <- ifelse(predicted_values >= 0.5, 1, 0)

conf_matrix <- table(
  Actual = heart_data_imputed$condition,
  Predicted = predicted_classes
)
cat("\nMatrice de confusion:\n")
print(conf_matrix)

cm <- confusionMatrix(
  as.factor(predicted_classes),
  as.factor(heart_data_imputed$condition),
  positive = "1"
)
cat("\nMetriques de classification:\n")
print(cm)

roc_curve <- roc(heart_data_imputed$condition, predicted_values)
auc_value <- as.numeric(auc(roc_curve))

png(file.path(plots_dir, "07_roc_curve.png"), width = 900, height = 600)
plot(roc_curve, main = sprintf("Courbe ROC (AUC = %.3f)", auc_value), col = "blue", lwd = 3)
dev.off()

cat(sprintf("\nAUC: %.4f\n", auc_value))

hosmer_test <- hoslem.test(heart_data_imputed$condition, fitted(selected_model), g = 10)
cat("\nTest de Hosmer-Lemeshow:\n")
print(hosmer_test)

write.csv(wald_table, file.path(results_dir, "wald_table.csv"), row.names = FALSE)
write.csv(as.data.frame(conf_matrix), file.path(results_dir, "confusion_matrix.csv"), row.names = FALSE)

sink(file.path(results_dir, "model_summary.txt"))
cat("Modele selectionne\n")
print(summary(selected_model))
cat("\nGlobal LR test\n")
print(global_lr_test)
cat("\nInteraction LR test\n")
print(partial_lr_interaction)
cat("\nHosmer-Lemeshow\n")
print(hosmer_test)
cat(sprintf("\nAUC: %.4f\n", auc_value))
sink()

sink(file.path(results_dir, "session_info.txt"))
print(sessionInfo())
sink()

cat("\nExecution terminee. Resultats exportes dans le dossier 'results/'.\n")
