# The Cost of Childcare in America

Data and code behind the better&bad piece on childcare: why it costs so much, what regulation has to do with it, and what New Mexico's universal childcare can teach the rest of the country.

![Child care eats about 12% of income almost everywhere](images/affordability_plot.png)

## Key findings

- **Childcare eats about 12% of family income almost everywhere.** In the typical county, center-based infant care costs 11.6% of median family income (2022). The federal government calls 7% affordable.
- **D.C. has the most expensive childcare in the country.** Infant center care averages $25,480 a year and toddler care $23,431. Massachusetts is second.
- **Two kids in childcare costs more than rent in most of the country.** Section 4 of the script compares one infant plus one toddler in center care to median rent, county by county.
- **States with looser ratios have cheaper care.** Each extra toddler a state lets one adult watch goes with about $1,330 (roughly 10%) lower annual prices. That's a raw correlation across 48 states and D.C., in line with [research](https://www.mercatus.org/publications/regulation/regulation-and-cost-child-care) that finds 9–20% after controlling for state differences.

## How to run it

1. Download this repo: green **Code** button > **Download ZIP**, then unzip.
2. Download `NDCP2022.xlsx` from the [DOL Women's Bureau](https://www.dol.gov/agencies/wb/topics/featured-childcare) and put it in the `data/` folder. It's about 90MB, so it isn't stored here.
3. Get a free [Census API key](https://api.census.gov/data/key_signup.html) (needed for the rent comparison only) and run `tidycensus::census_api_key("YOUR_KEY", install = TRUE)` once.
4. Open the folder in RStudio and run `child_care.R` top to bottom. Missing packages install automatically. Charts save to `output/`.

## What's in here

| File | What it is |
|---|---|
| `child_care.R` | All the analysis and charts, in order |
| `data/toddler_ratio_vs_price.csv` | Mandated toddler ratio and toddler center price by state |
| `data/NDCP2022.xlsx` | County childcare prices, 2008–2022 (download separately, see above) |
| `images/` | Charts used in the article |

## Data sources

- **County childcare prices, 2008–2022:** [U.S. Department of Labor Women's Bureau, National Database of Childcare Prices](https://www.dol.gov/agencies/wb/topics/featured-childcare). Prices are weekly medians; the script multiplies by 52.
- **Median rent:** U.S. Census Bureau, American Community Survey 5-year estimates (table B25064), via [tidycensus](https://walker-data.com/tidycensus/).
- **Toddler ratios by state:** [First Five Years Fund, Ratios by State (2026)](https://www.ffyf.org/wp-content/uploads/2026/05/Ratios-By-State.pdf).
- **Toddler center prices by state, 2024:** [Child Care Aware of America, 2024 Affordability Analysis](https://info.childcareaware.org/hubfs/Affordability_Analysis_2024.pdf).

## Caveats

- **State averages are weighted** by the number of families with children under 6 in each county, so big counties count more.
- **Some states are missing.** The Women's Bureau has no price data for New Mexico and a few others; they show as grey on the maps.
- **States define "toddler" differently** (anywhere from 12 to 36 months). The age band behind each state's ratio is in the `ratio_age_note` column.
- **Some 2024 prices come from older surveys.** States marked `market rate survey` didn't report to Child Care Aware's 2025 survey, so their figure is from the state's most recent market rate survey.
- **The ratio chart is a correlation, not proof of cause.** Richer states tend to have both stricter rules and higher prices. The 9–20% figure from the research linked above controls for that.

---

*better&bad: our world is better. And still bad.* Read more at [betterandbad.com](https://betterandbad.com).
