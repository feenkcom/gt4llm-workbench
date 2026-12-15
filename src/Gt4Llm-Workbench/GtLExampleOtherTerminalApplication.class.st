"
I am the terminal of GtLExampleOtherPlatform: I run the wrapper with the other shell's program, so a launch with that platform runs no /bin/ command.
"
Class {
	#name : 'GtLExampleOtherTerminalApplication',
	#superclass : 'GtLTerminalApplication',
	#category : 'Gt4Llm-Workbench-Examples',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Examples'
}

{ #category : 'persistence' }
GtLExampleOtherTerminalApplication class >> jsonType [
	^ 'example.otherTerminal'
]

{ #category : 'launching' }
GtLExampleOtherTerminalApplication >> commandToOpen: aScriptFile titled: aTitle colored: anAppearance in: aWorkSession [
	^ aWorkSession environment platform shell commandToRun: aScriptFile
]

{ #category : 'accessing' }
GtLExampleOtherTerminalApplication >> label [
	^ 'Example terminal of the other platform'
]
