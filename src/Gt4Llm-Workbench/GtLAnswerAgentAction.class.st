"
I am the step of Answer permission that gives the agent the answer chosen for one of its pending permission requests or questions.

Only the ACP run mode answers from the workbench, and I am the commit point ({{gtMethod:GtLPlanStep>>#beCommitPoint}}, the step past which the operation goes forward, not back) of its plan ({{gtMethod:GtLAcpLaunchMode>>#addAnswerActionsTo:answer:host:}}). {{gtMethod:GtLAnswerAgentAction class>>#answer:}} keeps the answer ({{gtClass:GtLPermissionAnswer}} or {{gtClass:GtLQuestionAnswer}}) as literals: the launch id of the run that asked, the message for the agent image's ACP driver and the answer's text.

When I run, the driver gets the answer through the control channel ({{gtMethod:GtLAcpLaunchMode>>#answerLaunch:driverMessage:selector:answer:in:}}). I fail when the run that asked has ended, when its request is no longer pending (answered in the ACP tab, or cancelled), or when no answer was chosen.
"
Class {
	#name : 'GtLAnswerAgentAction',
	#superclass : 'GtLAgentAction',
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'instance creation' }
GtLAnswerAgentAction class >> answer: anAnswerOrNil [
	"The literals of the answer the driver takes (GtLPermissionAnswer, GtLQuestionAnswer): no answer chosen holds none, and fails when it runs."

	anAnswerOrNil ifNil: [ ^ self new ].
	^ self
		with: (Dictionary new
				at: 'launchId' put: anAnswerOrNil launchId;
				at: 'driverMessage' put: anAnswerOrNil driverMessage;
				at: 'driverSelector' put: anAnswerOrNil driverSelector asString;
				at: 'answer' put: anAnswerOrNil printString;
				yourself)
]

{ #category : 'declaring' }
GtLAnswerAgentAction class >> jsonType [
	^ 'agent.answer'
]

{ #category : 'declaring' }
GtLAnswerAgentAction class >> parameters [
	^ {GtLParameter named: #launchId kind: #string.
		GtLParameter named: #driverMessage kind: #string.
		GtLParameter named: #driverSelector kind: #string.
		GtLParameter named: #answer kind: #string}
]

{ #category : 'accessing' }
GtLAnswerAgentAction >> intent [
	^ 'the agent image gives the answer to the ACP agent that asked, as its tab would; the agent goes on'
]

{ #category : 'accessing' }
GtLAnswerAgentAction >> label [
	^ 'Answer the agent'
]

{ #category : 'running' }
GtLAnswerAgentAction >> performIn: aStep [
	(self at: #driverMessage)
		ifNil: [ ^ self
				error: 'no answer chosen: Answer permission lists the pending requests with their options' ].
	aStep
		message: ((self launchModeIn: aStep)
				answerLaunch: (self at: #launchId)
				driverMessage: (self at: #driverMessage)
				selector: (self at: #driverSelector) asSymbol
				answer: (self at: #answer)
				in: (self workSessionIn: aStep))
]
