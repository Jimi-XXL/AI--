# 백관야행 百棺夜行

> 내 장례식에 갔다. 그런데 관 속에서 누군가 문을 두드렸다.

귀문방주 연무진이 자기 장례 행렬을 쫓는 한국어 2D 무협 액션 게임. 첫 장 **내 장례식**과 60초 경공 수련을 플레이할 수 있습니다. 본편 2~5장은 아직 제작하지 않았습니다.

## 바로 플레이

- Windows x64는 배포용 ZIP을 풀고 `Baekgwan.exe`를 실행하세요. Godot 설치는 필요 없습니다. 서명되지 않은 개발용 빌드입니다.
- Linux x64는 압축을 푼 뒤 `chmod +x Baekgwan.x86_64`와 `./Baekgwan.x86_64`로 실행합니다.
- Web은 ZIP을 풀고 `index.html`이 있는 폴더에서 `python -m http.server 3000 --bind 127.0.0.1`을 실행한 후 브라우저 주소창에 `http://127.0.0.1:3000`을 입력하세요. 파일을 더블클릭하는 방식은 지원하지 않습니다. 키보드 또는 게임패드가 필요합니다.
- 소스는 Godot **4.7.2** 표준판에서 `project.godot`을 가져온 뒤 F5를 누릅니다. 첫 가져오기는 이미지와 소리 변환에 시간이 걸립니다.

## 조작

|행동|키보드|게임패드|
|---|---|---|
|이동 및 섬보 방향|WASD / 방향키|왼쪽 스틱 / 방향 패드|
|점프 · 벽차기 · 답보|Space|A|
|발판 아래로|아래 + Space|아래 + A|
|섬보|Shift 또는 L|B|
|쾌검|J|X|
|중검 · 공중 낙하 공격|K|Y|
|흑도 비기|I|LB|
|대화 · 확인 · 관 두드리기|Enter / E / Space|A|
|현재 대화 장면 건너뛰기|Tab|Y|
|일시 정지 · 장례 명부 · 조작법|Esc / P|Start|
|음소거|M|Back|
|저사양 모드 · 전체 화면|F10 · F11|—|

제목에서 위아래로 선택하고 Enter로 시작합니다. 마우스로 메뉴와 대사를 눌러도 됩니다. 자동으로 입력 기기에 따라 버튼 안내가 바뀝니다.

## 첫 판 팁

1. **비취색 마름모가 발끝 근처에 올 때** 점프를 다시 누르세요. 등롱은 높게, 지전은 빠르게, 날아오는 화살은 더 멀리 보내 줍니다. 답보에 성공할 때마다 섬보가 즉시 회복됩니다. 상여에 서서 이동하다 뛰어오를 수도 있습니다.
2. 지붕을 놓쳐도 아래 길은 이어집니다. 처마 양 끝 옆에서 점프하면 다시 올라갑니다. 오른쪽 위 답보 횟수를 채우거나 남은 호위를 물리치고 오른쪽 금빛 표식의 높이에 맞추세요. 모자란 답보 횟수는 재사용 가능한 등롱과 상여로 채울 수 있습니다.
3. J-J-J로 빠르게, J-K로 추격, J-J-K로 자세를 무너뜨리세요. 큰 공격 직전 상대를 향해 섬보로 파고들면 일섬이 발동합니다. 명중과 답보로 내공을 50 이상 모아 비기를 씁니다.
4. 철산이 바닥 전체를 붉게 물들이면 뛰세요. 떨어지는 기와를 답보한 직후 낙하 공격이 강해집니다. 철산의 비취색 막대가 차면 큰 피해를 줄 기회입니다.
5. 관에서 신호가 오면 확인 버튼을 세 번 누르세요. 정확한 박자를 요구하지 않습니다.
6. 구간 입장, 단서 획득, 수련 최고 기록과 설정을 로컬에 저장합니다. 일시 정지에서 명부를 읽거나 현재 구간을 다시 시작할 수 있습니다. 새 이야기를 확인하면 기존 이야기 진행과 명부만 초기화됩니다.

기본 창은 1280×720이며 FHD 16:9로 설계했습니다. 저사양 모드는 플레이 화면을 960×540으로 그려 확대합니다. 소프트웨어 렌더러인 llvmpipe와 SwiftShader가 감지되면 기본으로 켜집니다. 렌더링이 느릴 때는 창 크기도 줄여 보세요.

## 개발과 검증

Godot 4.7.2와 같은 버전의 공식 내보내기 템플릿이 필요합니다. 게임 자체는 GDScript만 사용하며 네트워크, 계정, 별도 패키지가 필요 없습니다.

```sh
godot --headless --editor --import
godot --headless --script tests/run.gd -- --test
godot --script tests/screens.gd -- --test
godot --resolution 1920x1080 --script tests/performance.gd -- --test
godot --resolution 1920x1080 --script tests/performance.gd -- --test --low
```

`--test`는 검증용 test.cfg를 사용합니다. 플레이어 기록은 Godot의 user://night.cfg에 있습니다. 화면 캡처와 성능 검사는 디스플레이가 필요합니다.

```sh
mkdir -p build/windows build/linux build/web
touch build/.gdignore
godot --headless --export-release Windows
godot --headless --export-release Linux
godot --headless --export-release Web
```

저장소에는 완성된 그림, 도트 시트, 음악과 글꼴을 포함했습니다. 대사를 추가할 때 한글 글꼴에 새 글자가 없다면 Linux에서 fonts-noto-cjk와 fonttools 설치 후 `tools/fonts.sh`를 실행하세요. 오디오는 Python의 numpy, scipy와 ffmpeg를 사용해 `python3 tools/score.py`로 재생성할 수 있습니다.

- `scripts/world.gd`는 60Hz 시뮬레이션, `routes.gd`는 구간과 명부, `footing.gd`는 답보 종류를 담당합니다.
- `scripts/game.gd`에서 입력과 장면 전환을 관리하고 `story.gd`에서 대사를 편집합니다. 화면과 소리는 stage, interface, sound 스크립트가 담당합니다.
- 장면과 캐릭터는 이 게임을 위해 생성한 원화를 가공했습니다. 원화의 글자는 장식이며 대사는 게임 내 한글 자막을 기준으로 합니다.
- Godot 및 포함 라이브러리의 고지는 docs/Godot-LICENSE.txt, docs/Godot-COPYRIGHT.txt에 있습니다. Noto Serif CJK KR와 Ma Shan Zheng 글꼴의 일부를 사용하며 라이선스는 fonts 폴더에 있습니다.
