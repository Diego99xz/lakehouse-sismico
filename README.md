# lakehouse-sismico
Pipeline medalhão de terremotos no Databricks, configurado com Databricks Asset Bundles.

## Pré-requisitos

- Databricks CLI instalado e autenticado para o workspace de destino.
- Permissões para executar jobs e criar objetos no Unity Catalog `sismos`.
- Compute serverless habilitado no workspace.

Autentique-se no workspace antes de validar ou implantar:

```shell
databricks auth login --host https://<workspace-url>
```

## Validar e implantar

O target `dev` é o padrão. O job é criado sem agendamento e só roda quando iniciado.

```shell
databricks bundle validate -t dev
databricks bundle deploy -t dev
databricks bundle run pipeline_terremotos -t dev
```

O job `pipeline_terremotos` executa os três notebooks existentes na raiz do repositório:

1. `01_bronze_ingestao.py`, uma tarefa para cada fonte (`usgs` e `emsc`).
2. `02_Silver.py`, uma tarefa para cada fonte, após as respectivas ingestões.
3. `03_gold.py`, após a conclusão das duas tarefas Silver.

Os parâmetros `ano` (`2025` por padrão) e `extrair` (`nao` por padrão) são enviados às tarefas Bronze e podem ser alterados nos parâmetros da execução. Com `extrair=nao`, o notebook usa os dados já existentes na landing; use `extrair=sim` para buscar dados nas APIs. O SQL `05_gold_desafio.sql` e o notebook legado `Extract.py` não fazem parte deste job.
