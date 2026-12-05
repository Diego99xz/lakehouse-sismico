# Lakehouse Sísmico | Engenharia de Dados

![Python](https://img.shields.io/badge/Python-3776AB?style=for-the-badge&logo=python&logoColor=white)
![SQL](https://img.shields.io/badge/SQL-4479A1?style=for-the-badge&logo=postgresql&logoColor=white)
![Apache Spark](https://img.shields.io/badge/Apache_Spark-E25A1C?style=for-the-badge&logo=apachespark&logoColor=white)
![Databricks](https://img.shields.io/badge/Databricks-FF3621?style=for-the-badge&logo=databricks&logoColor=white)
![Delta Lake](https://img.shields.io/badge/Delta_Lake-003366?style=for-the-badge&logoColor=white)
![Git](https://img.shields.io/badge/Git-F05032?style=for-the-badge&logo=git&logoColor=white)

## Sobre o projeto

Projeto de Engenharia de Dados desenvolvido no Databricks, utilizando a arquitetura Medallion (Bronze, Silver e Gold) para ingestão, processamento, transformação e disponibilização de dados sísmicos provenientes de duas APIs públicas.

O pipeline contempla desde a extração dos dados brutos até a construção de tabelas analíticas, aplicando conceitos de qualidade de dados, processamento incremental de arquivos, idempotência, governança, rastreabilidade e orquestração.

O ambiente é configurado como código utilizando Databricks Asset Bundles, permitindo a validação, implantação e execução do pipeline por meio da Databricks CLI.

## Objetivos

- Construir um pipeline de dados de ponta a ponta.
- Integrar múltiplas fontes com diferentes contratos de dados.
- Implementar uma arquitetura Lakehouse utilizando Delta Lake.
- Desenvolver processos de ingestão parametrizados e reutilizáveis.
- Garantir a integridade e a consistência dos dados entre as camadas.
- Implementar deduplicação e controle de versões dos registros.
- Disponibilizar tabelas analíticas para consumo.
- Automatizar a implantação e a orquestração do pipeline.

## Stack tecnológica

| Tecnologia | Aplicação |
|---|---|
| Python | Extração de APIs REST e funções parametrizadas |
| PySpark | Processamento e transformação de dados |
| SQL | Agregações, funções de janela e validações |
| Apache Spark | Processamento distribuído |
| Databricks | Plataforma de Engenharia de Dados |
| Delta Lake | Armazenamento transacional e versionamento |
| Unity Catalog | Organização, governança e rastreabilidade |
| Auto Loader | Ingestão incremental de arquivos |
| Structured Streaming | Processamento com `availableNow` |
| Change Data Feed | Rastreamento de alterações na Silver |
| Databricks Asset Bundles | Configuração e implantação como código |
| Databricks Jobs | Orquestração do pipeline |
| Git e GitHub | Controle de versão |

## Fontes de dados

O projeto utiliza duas APIs públicas que seguem o padrão FDSN.

| Fonte | Descrição |
|---|---|
| [USGS](https://earthquake.usgs.gov/fdsnws/event/1/) | United States Geological Survey |
| [EMSC](https://www.seismicportal.eu/fdsnws/event/1/) | European-Mediterranean Seismological Centre |

A carga histórica contempla eventos sísmicos de 2025 com magnitude mínima de 2,5.

Apesar de utilizarem o mesmo protocolo, as APIs possuem diferenças nos formatos de resposta, nomes dos campos, representação de datas e critérios de catalogação.

Essas diferenças são tratadas durante a ingestão e a padronização dos dados.

## Arquitetura de dados

```mermaid
flowchart TD
    A[USGS API] --> C[Extração parametrizada]
    B[EMSC API] --> C

    C --> D[Landing - GeoJSON]

    D --> E[Auto Loader]
    E --> F[Bronze - USGS]
    E --> G[Bronze - EMSC]

    F --> H[Silver - Eventos]
    G --> H

    H --> I[Gold - Por mês]
    H --> J[Gold - Por magnitude]
    H --> K[Gold - Por região]

    style D fill:#475569,color:#fff
    style F fill:#CD7F32,color:#fff
    style G fill:#CD7F32,color:#fff
    style H fill:#C0C0C0,color:#000
    style I fill:#FFD700,color:#000
    style J fill:#FFD700,color:#000
    style K fill:#FFD700,color:#000
```

### Landing

Responsável pelo armazenamento dos arquivos originais recebidos das APIs.

- Extração mensal parametrizada.
- Validação das contagens entre os endpoints `/count` e `/query`.
- Preservação do conteúdo original das respostas.
- Organização dos arquivos por fonte e período.
- Separação entre extração e processamento.

### Bronze — Ingestão

Responsável pela ingestão dos dados brutos em tabelas Delta.

- Ingestão utilizando Databricks Auto Loader.
- Processamento incremental de arquivos.
- Checkpoints independentes por fonte.
- Inferência de schema.
- Colunas de auditoria.
- Controle de arquivos já processados.
- Idempotência da carga.

**Tabelas:**

- `sismos.bronze.usgs_raw`
- `sismos.bronze.emsc_raw`

### Silver — Processamento e padronização

Responsável pela transformação dos dados brutos em um modelo padronizado e consistente.

- Explosão de estruturas JSON utilizando `explode`.
- Padronização de nomes e tipos de dados.
- Normalização de timestamps.
- Padronização dos tipos de eventos.
- Deduplicação pela chave composta `(fonte, id)`.
- Controle de versões utilizando funções de janela.
- Operações de `MERGE INTO`.
- Atualização somente quando existe uma revisão mais recente.
- Change Data Feed para rastreamento de alterações.

**Tabela:**

- `sismos.silver.eventos`

### Gold — Camada analítica

Responsável pela disponibilização dos dados agregados para análise e consumo.

| Tabela | Finalidade |
|---|---|
| `terremotos_por_mes` | Frequência de terremotos por mês e fonte |
| `terremotos_por_magnitude` | Distribuição e percentual por grau de magnitude |
| `terremotos_por_regiao` | Distribuição geográfica, magnitude máxima e profundidade média |

As tabelas consideram somente eventos classificados como `earthquake`.

A fonte é mantida no grão das agregações para evitar a soma indevida de eventos presentes nos dois catálogos.

## Qualidade e validação dos dados

Durante o desenvolvimento, foram implementadas validações para garantir a consistência entre as camadas.

- Conferência de volumetria entre API, Landing e Bronze.
- Comparação entre Bronze e Silver.
- Validação de IDs distintos por fonte.
- Verificação de campos nulos.
- Validação de idempotência.
- Conferência do histórico Delta.
- Validação dos percentuais por fonte.
- Conferência das agregações Gold com a Silver.

### Resultados obtidos

| Indicador | USGS | EMSC |
|---|---:|---:|
| Eventos na Silver | 29.323 | 79.515 |
| IDs distintos | 29.323 | 79.515 |
| Terremotos | 29.080 | 79.401 |
| Outros eventos | 243 | 114 |
| Terremotos de magnitude ≥ 5 | 2.129 | 2.168 |
| Magnitudes nulas | 0 | 0 |
| Lugares vazios | 0 | 0 |

### Reconciliação entre as camadas

| Fonte | Silver filtrada | Gold mês | Gold magnitude | Gold região |
|---|---:|---:|---:|---:|
| USGS | 29.080 | 29.080 | 29.080 | 29.080 |
| EMSC | 79.401 | 79.401 | 79.401 | 79.401 |

As três tabelas Gold apresentaram a mesma volumetria da Silver filtrada por fonte.

Os números representam os resultados obtidos durante as validações do projeto e podem variar conforme novas revisões dos catálogos sísmicos.

## Estrutura do repositório

```text
lakehouse-sismico/
├── 01_bronze_ingestao.py
├── 02_Silver.py
├── 03_gold.py
├── 05_gold_desafio.sql
├── Extract.py
├── databricks.yml
└── README.md
```

| Arquivo | Responsabilidade |
|---|---|
| `01_bronze_ingestao.py` | Extração e ingestão parametrizada |
| `02_Silver.py` | Transformação, padronização e MERGE |
| `03_gold.py` | Construção da Gold mensal |
| `05_gold_desafio.sql` | Construção das Gold por magnitude e região |
| `Extract.py` | Notebook legado de extração |
| `databricks.yml` | Configuração do Databricks Asset Bundle |

## Orquestração do pipeline

O job `pipeline_terremotos` é configurado utilizando Databricks Asset Bundles.

```mermaid
flowchart TD
    A[Bronze USGS] --> C[Silver USGS]
    B[Bronze EMSC] --> D[Silver EMSC]
    C --> D
    C --> E[Gold]
    D --> E

    style A fill:#CD7F32,color:#fff
    style B fill:#CD7F32,color:#fff
    style C fill:#C0C0C0,color:#000
    style D fill:#C0C0C0,color:#000
    style E fill:#FFD700,color:#000
```

A ingestão Bronze é realizada separadamente para cada fonte. O processamento Silver utiliza uma tabela compartilhada, e a Gold é executada após a conclusão das tarefas anteriores.

O notebook `05_gold_desafio.sql` e o notebook legado `Extract.py` não fazem parte do job atual.

## Pré-requisitos

- Databricks CLI instalado.
- Workspace Databricks disponível.
- Compute serverless habilitado.
- Permissões para executar Jobs.
- Permissões para criar objetos no Unity Catalog `sismos`.
- Git instalado.

## Configuração e execução

### 1. Verificar a Databricks CLI

```shell
databricks -v
```

### 2. Autenticar no workspace

```shell
databricks auth login --host https://SEU-WORKSPACE.cloud.databricks.com --profile dev
```

### 3. Validar a autenticação

```shell
databricks current-user me -p dev
```

### 4. Validar o Bundle

```shell
databricks bundle validate -t dev -p dev
```

### 5. Realizar o deploy

```shell
databricks bundle deploy -t dev -p dev
```

### 6. Executar o pipeline

```shell
databricks bundle run pipeline_terremotos -t dev -p dev
```

O target `dev` é o ambiente padrão. O job é criado sem agendamento e executado sob demanda.

## Parametrização

| Parâmetro | Valor padrão | Descrição |
|---|---|---|
| `ano` | `2025` | Ano de referência da extração |
| `extrair` | `nao` | Define se os dados serão extraídos das APIs |

Para utilizar os arquivos existentes na Landing:

```shell
databricks bundle run pipeline_terremotos -t dev -p dev --params extrair=nao
```

Para realizar uma nova extração:

```shell
databricks bundle run pipeline_terremotos -t dev -p dev --params ano=2025,extrair=sim
```

## Conceitos de Engenharia de Dados aplicados

- Arquitetura Medallion.
- Lakehouse.
- ETL e ELT.
- Ingestão de APIs REST.
- Processamento incremental de arquivos.
- Processamento distribuído.
- Data Quality.
- Data Lineage.
- Data Governance.
- Schema Enforcement.
- Idempotência.
- Deduplicação.
- Upsert e MERGE.
- Delta Lake Time Travel.
- Change Data Feed.
- Window Functions.
- Orquestração de pipelines.
- Implantação como código.

## Próximas evoluções

- Implementar extração incremental baseada na data de atualização dos eventos.
- Automatizar a execução periódica do pipeline.
- Integrar as tabelas Gold adicionais ao job.
- Implementar monitoramento e alertas de execução.
- Evoluir as validações automatizadas de qualidade de dados.
- Aprimorar a normalização geográfica.
- Desenvolver dashboards analíticos.

## Contexto acadêmico

Projeto desenvolvido durante a trilha de Engenharia de Dados Pleno, com foco na aplicação prática de arquitetura Lakehouse, Databricks, Spark e Delta Lake.

Material de referência: [Lakehouse Sísmico](https://github.com/ckoliveiraa/lakehouse-sismico).
