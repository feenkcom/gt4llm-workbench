"
I am the terminal program that a Terminal launch opens, such as Terminal.app on macOS ({{gtClass:GtLMacTerminalApplication}}).

I answer the command that opens a window running the wrapper script, titled and coloured for the work session ({{gtMethod:GtLTerminalApplication>>#commandToOpen:titled:colored:in:}}); the launch step spawns it. A launch opens the terminal its spec names, else the workbench's default for the host's system ({{gtMethod:GtLTerminalApplication class>>#defaultOn:}}: the subclass that says it is that system's, {{gtMethod:GtLTerminalApplication class>>#isDefaultOn:}}). Another terminal program is another subclass.
"
Class {
	#name : 'GtLTerminalApplication',
	#superclass : 'GtLTypedRecord',
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'accessing' }
GtLTerminalApplication class >> defaultOn: aHost [
	"The terminal application a launch opens on aHost when its profile names none, or nil where the system has none: the one whose class says it is the system's (isDefaultOn:)."

	^ (self allSubclasses
		detect: [ :each | each isAbstract not and: [ each isDefaultOn: aHost ] ]
		ifNone: [ nil ]) ifNotNil: [ :aClass | aClass new ]
]

{ #category : 'testing' }
GtLTerminalApplication class >> isAbstract [
	^ self == GtLTerminalApplication
]

{ #category : 'testing' }
GtLTerminalApplication class >> isDefaultOn: aHost [
	"Whether I am the terminal a launch on aHost opens when nothing names one."

	^ false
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
