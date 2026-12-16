"
I launch the agent wrapper as a detached background process without a terminal window; the examples' script agents run so (workers have no agent: GtLNoAgentLaunchMode). The form does not offer me: I define no formLabel of my own (GtLFormChoices class>>#classesUnder: takes only a class's own), and the summaries report my run mode as detached.
"
Class {
	#name : 'GtLDetachedLaunchMode',
	#superclass : 'GtLTerminalLaunchMode',
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'persistence' }
GtLDetachedLaunchMode class >> jsonType [
	^ 'detached'
]

{ #category : 'accessing' }
GtLDetachedLaunchMode >> formChoice [
	"Not offered in the form (no formLabel of my own, the inherited one does not count); the summaries report it as the run mode."

	^ #detached
]

{ #category : 'accessing' }
GtLDetachedLaunchMode >> label [
	^ 'detached process'
]

{ #category : 'launching' }
GtLDetachedLaunchMode >> start: aRun in: aWorkSession step: aStep [
	| aCommand |
	aCommand := aWorkSession environment platform shell
			commandToRun: (self wrapperFileOf: aRun in: aWorkSession).
	aCommand
		logFile: aWorkSession directory / 'logs' / ('agent-' , aRun launchId , '.log').
	aStep message: (aStep spawn: aCommand) printString
]

{ #category : 'launching' }
GtLDetachedLaunchMode >> startStepLabel [
	^ 'Start agent process'
]
