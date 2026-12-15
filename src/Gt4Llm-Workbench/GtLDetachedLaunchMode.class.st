"
I launch the agent wrapper as a detached background process without a terminal window (workers, script agents in examples).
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
