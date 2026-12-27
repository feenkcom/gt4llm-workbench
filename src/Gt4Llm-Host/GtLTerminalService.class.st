"
I am the terminals of a host: the terminal application a launch opens when nothing else names one.

{{gtMethod:GtLTerminalService>>#defaultTerminalType}} is the type of that terminal ('macTerminal', Terminal.app, on macOS), or nil where the system has no default, as on Linux, so the caller must name a terminal.
"
Class {
	#name : 'GtLTerminalService',
	#superclass : 'GtLHostService',
	#instVars : [
		'defaultTerminalType'
	],
	#category : 'Gt4Llm-Host-Host',
	#package : 'Gt4Llm-Host',
	#tag : 'Host'
}

{ #category : 'accessing' }
GtLTerminalService >> defaultTerminalType [
	^ defaultTerminalType
]

{ #category : 'accessing' }
GtLTerminalService >> defaultTerminalType: aStringOrNil [
	defaultTerminalType := aStringOrNil
]
