"
I am the detached run mode: the agent's wrapper script runs as a background process, with no terminal window.

The examples run their script agents so. No form or tool offers me (I have no formLabel of my own); a script chooses me with useRunMode:, and the summaries report the run mode as detached.

The wrapper execs the agent, so the process I spawn is the agent: the run records it at once, and a launch cut before its wait still knows its agent.
"
Class {
	#name : 'GtLDetachedRunMode',
	#superclass : 'GtLTerminalRunMode',
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'persistence' }
GtLDetachedRunMode class >> jsonType [
	^ 'detached'
]

{ #category : 'accessing' }
GtLDetachedRunMode >> formChoice [
	"Not offered in the form (no formLabel of my own, the inherited one does not count); the summaries report it as the run mode."

	^ #detached
]

{ #category : 'accessing' }
GtLDetachedRunMode >> label [
	^ 'detached process'
]

{ #category : 'accessing' }
GtLDetachedRunMode >> runsInPhrase [
	^ 'as a detached process'
]

{ #category : 'launching' }
GtLDetachedRunMode >> start: aRun in: aWorkSession step: aContext [
	"The wrapper execs the agent, so the process spawned here is the agent: its identity is recorded on the run and in session.json at once, and a launch cut before the wait still knows its agent."

	| aCommand aProcess |
	aCommand := aWorkSession system host shell
			commandToRun: (self wrapperFileOf: aRun in: aWorkSession).
	aCommand
		logFile: aWorkSession directory / 'logs' / ('agent-' , aRun launchId , '.log').
	aProcess := aContext spawn: aCommand.
	aRun
		identity: (aProcess asProcessIdentity copy
				launchId: aRun launchId;
				yourself).
	aWorkSession writeDescriptor.
	aContext message: aProcess asProcessIdentity printString
]

{ #category : 'steps' }
GtLDetachedRunMode >> startHostIntent [
	"A detached launch spawns its process with no terminal."

	^ #spawnDetached
]

{ #category : 'launching' }
GtLDetachedRunMode >> startStepLabel [
	^ 'Start agent process'
]
