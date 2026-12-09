# arduino-cli 빌드/업로드
#   make compile                          : 컴파일만
#   make upload PORT=/dev/cu.usbmodemXXXX : 컴파일 후 업로드 (PORT 생략 시 자동 탐색)
#   make ports                            : 연결된 보드 확인
FQBN   ?= arduino:avr:uno
SKETCH := firmware/ecg_measure_live
PORT   ?= $(shell arduino-cli board list | awk '/arduino:avr/{print $$1; exit}')

.PHONY: compile upload ports

compile:
	arduino-cli compile --fqbn $(FQBN) --output-dir build $(SKETCH)

upload: compile
	@test -n "$(PORT)" || (echo "PORT 없음: make upload PORT=/dev/cu.usbmodemXXXX" && exit 1)
	arduino-cli upload --fqbn $(FQBN) -p $(PORT) --input-dir build $(SKETCH)

ports:
	arduino-cli board list
