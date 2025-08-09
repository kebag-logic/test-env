PYTHON := python3
PIP := pip3
SUDO := sudo
REQ_FILE := requirements.txt
SRC_DIR := src
EXEC_NAME := ethernet_tester.py
TEST := pytest
TEST_DIR := test
TEST_NAME := ethernet_tester_test.py

install:
	$(PIP) install -r $(REQ_FILE)

test:
	PYTHONPATH=$(PWD) $(TEST) $(TEST_DIR)/$(TEST_NAME) -v

run-sudo:
	$(SUDO) $(PYTHON) $(SRC_DIR)/$(EXEC_NAME)

.PHONY: install test run-sudo