"
I am the step of Answer the agent that gives the agent the answer chosen for one of its pending permission requests or questions.

Only the ACP run mode answers from the workbench, and I am the commit point ({{gtMethod:GtLPlanStep>>#beCommitPoint}}, the step past which the operation goes forward, not back) of its plan ({{gtMethod:GtLAcpRunMode>>#addAnswerActionsTo:answer:host:}}). {{gtMethod:GtLAnswerAgentAction class>>#answer:}} keeps the answer ({{gtClass:GtLPermissionAnswer}} or {{gtClass:GtLQuestionAnswer}}) as literals: the launch id of the run that asked, the message for the agent image's ACP driver and the answer's text.

When I run, the driver gets the answer through the control channel ({{gtMethod:GtLAcpRunMode>>#answerLaunch:driverSource:answer:in:}}). I fail when the run that asked has ended, when its request is no longer pending (answered in the ACP tab, or cancelled), or when no answer was chosen.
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
				at: 'driverSource' put: anAnswerOrNil driverSource;
				at: 'answer' put: anAnswerOrNil printString;
				yourself)
]

{ #category : 'declaring' }
GtLAnswerAgentAction class >> jsonType [
	^ 'agent.answer'
]

{ #category : 'declaring' }
GtLAnswerAgentAction class >> parameters [
	^ {GtLActionParameter named: #launchId kind: #string.
		GtLActionParameter named: #driverSource kind: #string.
		GtLActionParameter named: #answer kind: #string}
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
GtLAnswerAgentAction >> performIn: aContext [
	(self at: #driverSource)
		ifNil: [ ^ self
				error: 'no answer chosen: Answer the agent lists the pending requests with their options' ].
	aContext
		message: ((self runModeIn: aContext)
				answerLaunch: (self at: #launchId)
				driverSource: (self at: #driverSource)
				answer: (self at: #answer)
				in: (self workSessionIn: aContext))
]
