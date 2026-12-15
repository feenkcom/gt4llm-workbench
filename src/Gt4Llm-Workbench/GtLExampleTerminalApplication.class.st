"
I am a client-shaped terminal application for examples: I run the launch script with /bin/sh and set no log file, so that examples see an agent launched through a terminal that is not the built-in one. A client adds its terminal the same way, as a subclass of GtLTerminalApplication with a jsonType that answers the command to open (commandToOpen:titled:colored:in:), and names it in a profile's template (terminalApplication:) or as its platform's default terminal.
"
Class {
	#name : 'GtLExampleTerminalApplication',
	#superclass : 'GtLTerminalApplication',
	#category : 'Gt4Llm-Workbench-Examples',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Examples'
}

{ #category : 'persistence' }
GtLExampleTerminalApplication class >> jsonType [
	^ 'example.terminal'
]

{ #category : 'launching' }
GtLExampleTerminalApplication >> commandToOpen: aScriptFile titled: aTitle colored: anAppearance in: aWorkSession [
	^ GtLCommand executable: '/bin/sh' arguments: {aScriptFile fullName}
]

{ #category : 'accessing' }
GtLExampleTerminalApplication >> label [
	^ 'Example shell'
]
