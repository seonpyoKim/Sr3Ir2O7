# Sr₃Ir₂O₇

Sr₃Ir₂O₇ 연구를 위한 Julia 프로젝트입니다. `Sr3Ir2O7` 패키지에 계산 코드를 모으고
Jupyter 노트북에서 시뮬레이션을 실행합니다.

## 코드 규칙

| 위치 | 용도 |
| --- | --- |
| [`src/`](src/) | 물리 모델, 자료형, 수치 알고리즘, 여러 실험에서 재사용하는 함수 |
| [`notebooks/`](notebooks/) | 시뮬레이션별 실행 노트북(`.ipynb`). 파라미터 설정, 함수 호출, 결과 저장과 시각화 |
| [`data/raw/`](data/raw/) | 입력 데이터 원본. 계산 중 덮어쓰지 않습니다. |
| [`data/results/`](data/results/) | 계산 결과와 생성한 그림 |
| [`test/`](test/) | Julia 패키지 테스트 |
| [`examples/`](examples/) | 이전 연구의 Julia 예시 원본. 새 패키지와 노트북에서 불러오지 않습니다. |

- 연구 코드, 테스트, 노트북의 모든 코드 셀은 Julia로 작성합니다.
- 새 계산 코드는 `src/`에 작성하고 [패키지 진입점](src/Sr3Ir2O7.jl)에서 불러옵니다.
  노트북에서는 `using Sr3Ir2O7`으로 패키지를 사용합니다.
- 노트북에 입력값과 단위를 기록하고 새 커널에서 위부터 모든 셀을 실행할 수 있게 합니다.
  커밋 전에는 출력과 실행 번호를 지웁니다.
- 경로는 프로젝트 루트를 기준으로 구성합니다. 예를 들어 결과 디렉토리는
  `pkgdir(Sr3Ir2O7, "data", "results")`로 찾을 수 있습니다.
- 데이터와 Jupyter 체크포인트는 기본적으로 Git에서 제외합니다.
  의존성을 변경할 때는 `Project.toml`과 `Manifest.toml`을 함께 관리합니다.

보관한 `examples/HD_SCBA*.jl`은 별도로 `MKL`을 사용합니다.
기존 예시의 의존성은 새 패키지 환경에 포함하지 않습니다.

## JupyterLab 환경 설정

Julia 1.13과 Conda가 필요합니다. Python은 JupyterLab을 구동하는 데만 사용합니다.
아래 명령은 모두 저장소 루트에서 실행합니다.

### 처음 설치할 때

전용 Conda 환경을 만들고 그 안에 Julia 커널을 등록합니다.
커널은 노트북 위치에서 상위 디렉토리로 올라가며 `Project.toml`을 찾고,
이 프로젝트의 의존성과 Julia 표준 라이브러리만 사용합니다.

```sh
conda env create --file environment.yml
conda activate sr3ir2o7
IJULIA_NODEFAULTKERNEL=1 JUPYTER_DATA_DIR="$CONDA_PREFIX/share/jupyter" julia --project=. -e '
using Pkg
Pkg.instantiate()
import IJulia
IJulia.installkernel("Julia (Sr3Ir2O7)", "--project=@.", "--startup-file=no";
    specname="sr3ir2o7", env=Dict("JULIA_LOAD_PATH" => "@:@stdlib"))
'
```

### 노트북 실행

저장소 전체를 파일 탐색기에 표시하면서 점검 노트북을 엽니다.

```sh
conda activate sr3ir2o7
jupyter lab --ServerApp.root_dir=. notebooks/00_environment_check.ipynb
```

[`00_environment_check.ipynb`](notebooks/00_environment_check.ipynb)에서
**Julia (Sr3Ir2O7) 1.13** 커널을 선택하고 모든 셀을 실행합니다.
활성 프로젝트가 이 저장소의 `Project.toml`이고 마지막에
`환경 점검 통과 · sum(1:10) = 55`가 표시되면 정상입니다.

## 터미널에서 검증

패키지 테스트를 실행하고 새 Julia 커널에서 노트북 전체를 실행합니다.
실행 결과는 임시 디렉토리에 저장하므로 원본 노트북은 그대로 유지됩니다.

```sh
conda activate sr3ir2o7
julia --project=. -e 'using Pkg; Pkg.instantiate(); Pkg.test()'
jupyter nbconvert --execute --to notebook --output-dir="$(mktemp -d)" notebooks/00_environment_check.ipynb
```
