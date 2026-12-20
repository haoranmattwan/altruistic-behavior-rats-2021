# Failure to Find Altruistic Food Sharing in Rats

This study examined whether rats would leave food for a familiar cagemate when they could choose between food and social contact.

Wan, H., Kirkman, C., Jensen, G., & Hackenberg, T. D. (2021). [Failure to find altruistic food sharing in rats](https://doi.org/10.3389/fpsyg.2021.696025). *Frontiers in Psychology, 12*, 696025.

Haoran Wan and Cyrus Kirkman contributed equally as first authors.

[Data and original code on OSF](https://osf.io/jczsv/) · [Figures](Figures/) · [Presentations](Presentation/) · [Videos](Video/)

## Analysis

The [R script](Analysis/Analysis.R) fits three [Stan models](Analysis/stan/) for choice, response rates, and pellet allocation.

Install [CmdStanR and CmdStan](https://mc-stan.org/cmdstanr/) and save [`Raw_data.csv`](https://osf.io/qrbzj/) in `Analysis/`. Run this command from the project folder.

```sh
Rscript Analysis/Analysis.R
```

The [R package versions](renv.lock) were tested with CmdStan 2.40.0. The [MIT license](LICENSE) applies to the code.
