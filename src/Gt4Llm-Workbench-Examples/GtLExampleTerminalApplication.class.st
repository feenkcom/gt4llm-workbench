"
I am a client-shaped terminal application for examples: I run the launch script with `/bin/sh` and set no log file.

A client adds its terminal the same way: a subclass of {{gtClass:GtLTerminalApplication}} with a jsonType (the name of its type in session.json) that answers the command to open ({{gtMethod:GtLExampleTerminalApplication>>#commandToOpen:titled:colored:in:}}), named in a profile's template or as its host's default terminal. So examples see an agent launched through a terminal that is not the built-in one ({{gtClass:GtLMacTerminalApplication}}). Used by {{gtMethod:GtLWorkSessionAgentExamples>>#clientTerminalWithoutALogFileLaunchesItsAgent}}, {{gtClass:GtLWorkbenchClaudeFolderExamples}} (the logins) and {{gtMethod:GtLWorkbenchRequestFormExamples>>#formChoosesTheClaudeSetupAndItsFolder}}.
"
Class {
	#name : 'GtLExampleTerminalApplication',
	#superclass : 'GtLTerminalApplication',
	#category : 'Gt4Llm-Workbench-Examples-Support',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Support'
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
