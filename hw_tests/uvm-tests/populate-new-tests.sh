#!/bin/bash

set -x
SCRIPT=$(realpath -s "$0")
SCRIPT_NAME=$(basename $SCRIPT)
SCRIPTPATH=$(dirname "$SCRIPT")


function generate()
{
	local path_to_uvm_prj=uvm-${1}
	local suffixes="tb-top env scoreboard sequencer transactions driver interface monitor"
	if [ "$1" == "help" ]; then
		echo "  -  gen [project_name]: Create a project name form the template "
		echo "	   needed for UVM."
		echo "     The folder location will uvm-project_name/"
		echo "     Addtionally, it will create also the files for UVM:"
		echo "     - project_name.sv: the design to test"
		for suffix in $suffixes
		do
			echo "     - project_name-$suffix.sv"
		done
		return
	fi

	echo "Generating files..."

	mkdir -p $path_to_uvm_prj/hdl
	for suffix in $suffixes
	do
		echo " Generating ${path_to_uvm_prj}/hdl/${1}_${suffix}"
		touch $path_to_uvm_prj/hdl/${1}_${suffix}
	done

	# TODO change path
	cp  $SCRIPTPATH/uvm-template/Makefile $path_to_uvm_prj
	sed -i "s/@@PROJECT_NAME@@/${1}/g" $path_to_uvm_prj/Makefile

	# Update the source makefile
	last_line=$(tail -n 1 makefile.mk)
	sed -i "s#${last_line}#${last_line} \\\\ #g" makefile.mk
	echo "        ${path_to_uvm_prj}" >> makefile.mk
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

if [ -d $1 ]; then
	echo "ERR: Cannot overwrite existing folder ${1}"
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
