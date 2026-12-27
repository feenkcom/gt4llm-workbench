"
I am the terminal program that a Terminal launch opens, such as Terminal.app on macOS ({{gtClass:GtLMacTerminalApplication}}).

I answer the command that opens a window running the wrapper script, titled and coloured for the work session ({{gtMethod:GtLTerminalApplication>>#commandToOpen:titled:colored:in:}}); the launch step spawns it. A launch opens the terminal its spec names, else the host's default ({{gtMethod:GtLHost>>#defaultTerminalApplication}}: the subclass whose jsonType the host's terminal service names). Another terminal program is another subclass.
"
Class {
	#name : 'GtLTerminalApplication',
	#superclass : 'GtLTypedRecord',
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'testing' }
GtLTerminalApplication class >> isAbstract [
	^ self == GtLTerminalApplication
]

{ #category : 'persistence' }
GtLTerminalApplication class >> jsonRole [
	^ #terminalApplication
]

{ #category : 'launching' }
GtLTerminalApplication >> commandToOpen: aScriptFile titled: aTitle colored: anAppearance in: aWorkSession [
	"Answers the command that opens a terminal running aScriptFile; the launch step spawns it and records it."

	^ self subclassResponsibility
]
