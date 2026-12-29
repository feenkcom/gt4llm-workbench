"
I am the commit point of a Terminal or detached launch ({{gtMethod:GtLPlanStep>>#beCommitPoint}}): I start the agent's process.

From here on, stopping the launch means stopping the agent. The run mode does the start: {{gtMethod:GtLTerminalRunMode>>#start:in:step:}} opens a terminal window that runs the run's wrapper script, and {{gtMethod:GtLDetachedRunMode>>#start:in:step:}} spawns the wrapper as a background process and records its identity at once. The run mode also gives me my label and the host intent I need ({{gtMethod:GtLStartAgentProcessAction class>>#launchStep:label:hostIntent:}}): Open terminal (terminalLaunch) or Start agent process (spawnDetached), and my intent says which of the two I do.
"
Class {
	#name : 'GtLStartAgentProcessAction',
	#superclass : 'GtLAgentRunAction',
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'declaring' }
GtLStartAgentProcessAction class >> jsonType [
	^ 'agent.startProcess'
]

{ #category : 'instance creation' }
GtLStartAgentProcessAction class >> launchStep: anIndex label: aLabel hostIntent: anIntent [
	"anIntent is the run mode's: a terminal opens one (#terminalLaunch), a detached launch spawns a process (#spawnDetached)."

	^ (self launchStep: anIndex)
		at: 'label' put: aLabel;
		at: 'hostIntent' put: anIntent asString;
		yourself
]

{ #category : 'declaring' }
GtLStartAgentProcessAction class >> parameters [
	^ super parameters
		, {GtLActionParameter named: #label kind: #string.
				(GtLActionParameter named: #hostIntent kind: #string) default: nil}
]

{ #category : 'declaring' }
GtLStartAgentProcessAction >> hostIntent [
	^ (self at: #hostIntent) ifNotNil: [ :anIntent | anIntent asSymbol ]
]

{ #category : 'accessing' }
GtLStartAgentProcessAction >> intent [
	^ self hostIntent = #spawnDetached
		ifTrue: [ 'starts the agent''s process without a terminal; from here stopping means stopping the agent' ]
		ifFalse: [ 'opens the terminal that runs the agent; from here stopping means stopping the agent' ]
]

{ #category : 'accessing' }
GtLStartAgentProcessAction >> label [
	^ (self at: #label) ifNil: [ 'Start agent process' ]
]

{ #category : 'running' }
GtLStartAgentProcessAction >> performIn: aContext [
	(self runModeIn: aContext)
		start: (self runIn: aContext)
		in: (self workSessionIn: aContext)
		step: aContext
]
