"
I open a terminal window running a script, titled and coloured for the work session, through the process runner.
"
Class {
	#name : 'GtLTerminalApplication',
	#superclass : 'GtLWorkbenchStrategy',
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
