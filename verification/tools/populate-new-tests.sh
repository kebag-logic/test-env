#!/bin/bash

set -e
SCRIPT=$(realpath -s "$0")
SCRIPT_NAME=$(basename $SCRIPT)
SCRIPTPATH=$(dirname "$SCRIPT")

uvm_prjs_path=$SCRIPTPATH/../uvm
uvm_template_path=$uvm_prjs_path/template

function generate()
{
	local path_to_uvm_prj=$uvm_prjs_path/${1}
	local suffixes="tb-top env scoreboard sequencer transactions driver interface monitor"

	if [ "$1" == "help" ]; then
		echo "  -  gen [project_name]: Create a project name form the template "
		echo "	   needed for UVM."
		echo "     The folder location will be verification/uvm/project_name/"
		echo "     Addtionally, it will create also the files for UVM:"
		for suffix in $suffixes
		do
			echo "     - project_name_$suffix.sv"
		done
		return
	fi

	if [ -d $path_to_uvm_prj ]; then
		echo "ERR: Cannot overwrite existing folder ${path_to_uvm_prj}"
		exit 255
	fi

	echo "Generating files..."

	mkdir -p $path_to_uvm_prj/hdl
	for suffix in $suffixes
	do
		echo " Generating ${path_to_uvm_prj}/hdl/${1}_${suffix}.sv"
		touch $path_to_uvm_prj/hdl/${1}_${suffix}.sv
	done

	cp  $uvm_template_path/Makefile $path_to_uvm_prj
	sed -i "s/@@PROJECT_NAME@@/${1}/g" $path_to_uvm_prj/Makefile
}

function print_usage()
{
	if [ "$1" == "comp" ];then
		echo "$0"
		return
	elif [ "$1" == "help" ]; then
		echo "  -  help: prints this help"
		return
	fi

	echo "=================================================================================="
	echo "Usage for ${SCRIPT_NAME}:"
	echo ""
	echo "${SCRIPT_NAME} [options] [arguments]"
	echo ""
	echo "Options:  "
	for fnc in $(compgen -A function)
	do 
		# for now, does not exists
		if [ "$fnc" != "_autocompleteme" ];then
			echo "  - ${fnc}: $(eval ${fnc} \"help\")"
		fi
	done
	echo ""
	echo ""
}

if [ $# -ne 2 ]; then
	echo "ERR: Invalid number of arguments"
	print_usage
	exit 255
fi

case $1 in
	--help)
		print_usage
		;;
	-h)
		print_usage
		;;
	*)
		$@
		;;
esac
