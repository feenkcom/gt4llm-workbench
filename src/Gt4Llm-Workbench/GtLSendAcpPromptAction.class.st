"
I am the step of Continue the conversation that sends a prompt into the live ACP session of a run that waits for one.

The planner takes me instead of a new launch when the run mode can prompt the live run ({{gtMethod:GtLAcpRunMode>>#canPromptTheLiveRun:in:}}); I name that run by its launch id myself, since no Prepare launch made it. {{gtMethod:GtLAcpRunMode>>#sendPrompt:to:in:}} gives the prompt to the session in the agent image and marks the run prompted; the run, its ACP tab and its adapter stay.

An empty prompt sends nothing: the session goes on waiting for one, from the workbench or in its chat.
"
Class {
	#name : 'GtLSendAcpPromptAction',
	#superclass : 'GtLAgentPromptAction',
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'declaring' }
GtLSendAcpPromptAction class >> jsonType [
	^ 'agent.acp.sendPrompt'
]

{ #category : 'declaring' }
GtLSendAcpPromptAction class >> parameters [
	^ super parameters , {GtLActionParameter named: #launchId kind: #string}
]

{ #category : 'instance creation' }
GtLSendAcpPromptAction class >> run: aRun prompt: aDictionary [
	^ (self
		with: (Dictionary new
				at: 'launchId' put: aRun launchId;
				yourself))
		in: [ :anAction | 
			aDictionary keysAndValuesDo: [ :aKey :aValue | anAction at: aKey put: aValue ].
			anAction ]
]

{ #category : 'accessing' }
GtLSendAcpPromptAction >> intent [
	^ self sendsNothing
		ifTrue: [ 'sends nothing: the live ACP session already waits for a prompt; it is neither closed nor loaded again' ]
		ifFalse: [ 'gives the prompt to the live ACP session in the agent image and marks the run prompted, so its agent works and its answer from before is no longer the last; the run, its chat tab and its adapter stay' ]
]

{ #category : 'accessing' }
GtLSendAcpPromptAction >> label [
	^ self sendsNothing
		ifTrue: [ 'Leave the ACP session waiting' ]
		ifFalse: [ 'Send the prompt to the ACP session' ]
]

{ #category : 'running' }
GtLSendAcpPromptAction >> performIn: aContext [
	| aWorkSession aRun aPrompt |
	aWorkSession := self workSessionIn: aContext.
	aRun := self runIn: aContext.
	aPrompt := self promptIn: aContext.
	aPrompt trimBoth
		ifEmpty: [ ^ aContext
				message: 'nothing sent: the ACP session of run ' , aRun launchId
						, ' waits for a prompt here or in its chat' ].
	aContext
		message: ((self runModeIn: aContext)
				sendPrompt: aPrompt
				to: aRun
				in: aWorkSession)
]

{ #category : 'testing' }
GtLSendAcpPromptAction >> sendsNothing [
	"A literal prompt that is empty: the live session waits for one."

	^ (self at: #prompt) notNil and: [ (self at: #prompt) trimBoth isEmpty ]
]
