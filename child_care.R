################################################################################
# better&bad — The cost of childcare in America
#
# Reproduces the charts and numbers in the better&bad childcare piece:
#   1. Childcare as a share of family income (vs. the federal 7% benchmark)
#   2. Most expensive states for infant and toddler center care (D.C. tops both)
#   3. Two kids in childcare vs. rent, by county
#   4. Mandated toddler ratios vs. toddler care prices, by state
#
# HOW TO RUN
#   1. Download this repo (green "Code" button > Download ZIP) and unzip it.
#   2. Download NDCP2022.xlsx from the DOL Women's Bureau and put it in data/
#      https://www.dol.gov/agencies/wb/topics/featured-childcare
#      (toddler_ratio_vs_price.csv is already in data/)
#   3. Open the folder in RStudio (or setwd() to it) and run this script top to bottom.
#   4. Section 3 needs a free Census API key: https://api.census.gov/data/key_signup.html
#
# Charts are saved to output/.
################################################################################


# ---- 0. Setup ----------------------------------------------------------------

packages <- c("tidyverse", "readxl", "matrixStats", "maps", "tidycensus", "broom", "scales")
missing  <- setdiff(packages, rownames(installed.packages()))
if (length(missing) > 0) install.packages(missing)

library(tidyverse)
library(readxl)
library(tidycensus)

dir.create("output", showWarnings = FALSE)

# better&bad colors (swap in your own)
bb_purple <- "#6c63ff"
bb_dark   <- "#312e81"
bb_light  <- "#e0e1fb"
bb_text   <- "#1a1a1a"

theme_bb <- function() {
  theme_minimal(base_size = 14) +
    theme(plot.title    = element_text(face = "bold", hjust = 0.5, size = 18),
          plot.subtitle = element_text(hjust = 0.5),
          plot.caption  = element_text(color = "grey50", hjust = 0.5),
          panel.grid.minor = element_blank())
}

theme_bb_map <- function() {
  theme_void(base_size = 14) +
    theme(plot.title    = element_text(face = "bold", hjust = 0.5, size = 18),
          plot.subtitle = element_text(hjust = 0.5),
          plot.caption  = element_text(color = "grey50", hjust = 0.5),
          legend.position = "top")
}


# ---- 1. Load the data -----------------------------------------------------------

# National Database of Childcare Prices (DOL Women's Bureau), county level, 2008-2022.
# Prices are WEEKLY, so multiply by 52 for annual.
#   MCINFANT  = median weekly price, center-based infant care
#   MCTODDLER = median weekly price, center-based toddler care
#   MFI       = median family income
cc <- read_excel("data/NDCP2022.xlsx") |>
  mutate(fam_w_kids = H_UNDER6_BOTHWORK + H_UNDER6_FWORK + H_UNDER6_MWORK + H_UNDER6_SINGLEM)

# Mandated toddler ratios (First Five Years Fund, 2026) and toddler center prices
# (Child Care Aware of America, 2024) by state
ratio <- read_csv("data/toddler_ratio_vs_price.csv")


# ---- 2. Childcare as a share of family income ----------------------------------------

affordability <- cc |>
  filter(STUDYYEAR == 2022, !is.na(MCINFANT), !is.na(MFI)) |>
  mutate(infant_care = MCINFANT * 52,
         share       = infant_care / MFI * 100)

# Headline: the typical county
affordability |>
  summarise(median_share   = median(share),
            weighted_share = weighted.mean(share, fam_w_kids, na.rm = TRUE),
            pct_above_7    = mean(share > 7) * 100,
            n_counties     = n())

affordability_plot <- affordability |>
  ggplot(aes(MFI, share)) +
  geom_point(alpha = 0.3, color = bb_purple, size = 2) +
  geom_hline(yintercept = 7, linetype = "dashed") +
  annotate("text", x = 50000, y = 5.5, label = "\u201cAffordable,\u201d says our government (7%)") +
  scale_x_continuous(labels = scales::dollar_format()) +
  scale_y_continuous(labels = scales::percent_format(scale = 1)) +
  coord_cartesian(xlim = c(30000, 150000), ylim = c(3, 25)) +
  labs(title    = "Child care eats about 12%\nof income almost everywhere",
       subtitle = "Each dot is a county",
       x = "Median family income", y = "Infant care as % of family income",
       caption  = "Source: DOL Women's Bureau, NDCP 2022 | better&bad") +
  theme_bb()

affordability_plot
ggsave("output/affordability_plot.png", affordability_plot, width = 8, height = 8, dpi = 300, bg = "white")


# ---- 3. Most expensive states -------------------------------------------------------
# State averages weighted by the number of families with kids under 6 in each county.

state_costs <- cc |>
  filter(STUDYYEAR == 2022) |>
  group_by(region = tolower(STATE_NAME)) |>
  summarise(infant  = weighted.mean(MCINFANT,  fam_w_kids, na.rm = TRUE) * 52,
            toddler = weighted.mean(MCTODDLER, fam_w_kids, na.rm = TRUE) * 52) |>
  mutate(across(c(infant, toddler), \(x) if_else(is.nan(x), NA_real_, x)))

state_costs |> arrange(desc(infant))   # D.C. first for infants
state_costs |> arrange(desc(toddler))  # ...and for toddlers

dc_toddler <- state_costs |> filter(region == "district of columbia") |> pull(toddler)

state_map <- map_data("state") |>
  left_join(state_costs, by = "region") |>
  ggplot() +
  geom_polygon(aes(long, lat, group = group, fill = toddler), color = "white", linewidth = 0.3) +
  scale_fill_steps(low = bb_light, high = bb_dark, n.breaks = 6, na.value = "grey85",
                   labels = scales::label_dollar(scale = 1/1000, suffix = "K"),
                   name = "Toddler center care, per year") +
  annotate("segment", x = -77.04, y = 38.9, xend = -72.8, yend = 36.6, color = bb_text) +
  annotate("point", x = -77.04, y = 38.9, size = 4, shape = 21, fill = bb_dark, color = "white") +
  annotate("text", x = -72.6, y = 36.4, hjust = 0, fontface = "bold",
           label = paste0("D.C.\n", scales::dollar(round(dc_toddler)))) +
  coord_map("albers", lat0 = 39, lat1 = 45) +
  labs(title   = "Childcare costs are highest\nin our nation's capital",
       caption = "Grey = no data\nSource: DOL Women's Bureau, NDCP 2022 | better&bad") +
  theme_bb_map() +
  guides(fill = guide_colorsteps(title.position = "top", title.hjust = 0.5, barwidth = unit(8, "cm")))

state_map
ggsave("output/state_map.png", state_map, width = 9, height = 7, dpi = 300, bg = "white")


# ---- 4. Two kids in childcare vs. rent ----------------------------------------------
# Needs a Census API key. Run this once with your key:
# census_api_key("YOUR_KEY_HERE", install = TRUE)

rent <- map_dfr(2020:2022, \(y)
  get_acs(geography = "county", variables = "B25064_001",   # median gross rent, monthly
          year = y, survey = "acs5") |>
    transmute(COUNTY_FIPS_CODE = as.numeric(GEOID), STUDYYEAR = y, rent = estimate))

care_rent <- cc |>
  filter(STUDYYEAR >= 2020, !is.na(MCINFANT), !is.na(MCTODDLER)) |>
  inner_join(rent, by = c("COUNTY_FIPS_CODE", "STUDYYEAR")) |>
  group_by(COUNTY_FIPS_CODE) |>
  slice_max(STUDYYEAR, n = 1) |>                 # each county's latest year with both
  ungroup() |>
  transmute(fips           = COUNTY_FIPS_CODE,
            fam_w_kids,
            two_kids_care  = (MCINFANT + MCTODDLER) * 52,   # one infant + one toddler
            annual_rent    = rent * 12,
            ratio          = two_kids_care / annual_rent,
            more_than_rent = factor(if_else(ratio > 1, "More than rent", "Less than rent"),
                                    levels = c("More than rent", "Less than rent")))

headline <- care_rent |>
  summarise(n_counties   = n(),
            pct_counties = mean(ratio > 1) * 100,
            pct_families = weighted.mean(ratio > 1, fam_w_kids, na.rm = TRUE) * 100,
            median_ratio = matrixStats::weightedMedian(ratio, fam_w_kids, na.rm = TRUE))
headline

# County shapes joined on FIPS codes, not names
fips_lookup <- maps::county.fips |>
  mutate(polyname = sub(":.*", "", polyname)) |>
  distinct(polyname, .keep_all = TRUE)

counties <- map_data("county") |>
  mutate(polyname = paste(region, subregion, sep = ",")) |>
  left_join(fips_lookup, by = "polyname")

rent_map <- ggplot() +
  geom_polygon(data = counties, aes(long, lat, group = group), fill = "grey85") +
  geom_polygon(data = inner_join(counties, care_rent, by = "fips"),
               aes(long, lat, group = group, fill = more_than_rent),
               color = "white", linewidth = 0.05) +
  geom_polygon(data = map_data("state"), aes(long, lat, group = group),
               fill = NA, color = "white", linewidth = 0.3) +
  scale_fill_manual(values = c("More than rent" = bb_purple, "Less than rent" = "grey60")) +
  coord_map("albers", lat0 = 39, lat1 = 45) +
  labs(title    = sprintf("Child care for two kids costs more\nthan rent for %.0f%% of families",
                          headline$pct_families),
       subtitle = "Center care for an infant and a toddler vs. median rent, by county",
       caption  = "Grey = no price data (incl. New Mexico)\nSource: DOL Women's Bureau NDCP; Census ACS 5-year | better&bad",
       fill = NULL) +
  theme_bb_map()

rent_map
ggsave("output/rent_map.png", rent_map, width = 9, height = 7, dpi = 300, bg = "white")


# ---- 5. Toddler ratios vs. price ----------------------------------------------------

ratio_clean <- ratio |>
  filter(!is.na(toddler_center_price_2024)) |>
  mutate(highlight = abbr %in% c("MD", "MA", "DC", "MS", "ID"))

# In dollars: each extra toddler allowed per adult goes with about $1,330 lower prices
lm(toddler_center_price_2024 ~ toddler_ratio_kids_per_adult, data = ratio_clean) |>
  broom::tidy()

# In percent: about 10% lower prices per extra toddler
lm(log(toddler_center_price_2024) ~ toddler_ratio_kids_per_adult, data = ratio_clean) |>
  broom::tidy() |>
  mutate(pct_change = (exp(estimate) - 1) * 100)

# Correlation
cor(ratio_clean$toddler_ratio_kids_per_adult, ratio_clean$toddler_center_price_2024)

ratio_plot <- ratio_clean |>
  ggplot(aes(toddler_ratio_kids_per_adult, toddler_center_price_2024)) +
  geom_smooth(method = "lm", se = FALSE, color = "grey50") +
  geom_point(aes(color = highlight), size = 3, alpha = 0.8, show.legend = FALSE) +
  geom_text(data = \(d) filter(d, highlight), aes(label = abbr),
            nudge_x = 0.3, fontface = "bold") +
  scale_color_manual(values = c("FALSE" = "grey60", "TRUE" = bb_purple)) +
  scale_x_continuous(breaks = 3:9) +
  scale_y_continuous(labels = scales::dollar_format()) +
  labs(title    = "States that let providers watch more\ntoddlers have cheaper care",
       subtitle = "Each dot is a state",
       x = "Toddlers allowed per adult", y = "Center price of toddler care (2024)",
       caption  = "Source: Child Care Aware of America (2024); First Five Years Fund (2026) | better&bad") +
  theme_bb()

ratio_plot
ggsave("output/ratio_plot.png", ratio_plot, width = 8, height = 7, dpi = 300, bg = "white")
