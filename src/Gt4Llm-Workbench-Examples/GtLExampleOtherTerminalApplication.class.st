"
I am the terminal application of {{gtClass:GtLExampleOtherHost}}, the client-shaped second host of the examples.

I am a {{gtClass:GtLTerminalApplication}} that opens a launch by running its wrapper with the host's shell ({{gtMethod:GtLExampleOtherTerminalApplication>>#commandToOpen:titled:colored:in:}}), not with Terminal.app and osascript as {{gtClass:GtLMacTerminalApplication}} does, so a launch on that host runs no /bin/ command.
"
Class {
	#name : 'GtLExampleOtherTerminalApplication',
	#superclass : 'GtLTerminalApplication',
	#category : 'Gt4Llm-Workbench-Examples-Support',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Support'
}

{ #category : 'persistence' }
GtLExampleOtherTerminalApplication class >> jsonType [
	^ 'example.otherTerminal'
]

{ #category : 'launching' }
GtLExampleOtherTerminalApplication >> commandToOpen: aScriptFile titled: aTitle colored: anAppearance in: aWorkSession [
	^ aWorkSession environment host shell commandToRun: aScriptFile
]

{ #category : 'accessing' }
GtLExampleOtherTerminalApplication >> label [
	^ 'Example terminal of the other host'
]
