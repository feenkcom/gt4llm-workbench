"
I am the action of a {{gtClass:GtLSetupThenPromptHook}} once the agent image is ready: I run the hook's setup source in the image and keep its answer as the work session's setup result.

The source is evaluated as the body of a block, through the image's control channel ({{gtMethod:GtLWorkSessionImageController>>#evaluate:in:}}), and its answer comes back as a string. I persist it in session.json at once ({{gtMethod:GtLWorkSession>>#persistSetupResult:}}), so a later operation reads it as the fact setupResult even when this one stops after me, and I give it as my output setupResult, to which the launch step of the same Create refers.

My check is impossible when the image has no verified control channel; a setup that signals fails my step.
"
Class {
	#name : 'GtLRunSetupAction',
	#superclass : 'GtLAction',
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'declaring' }
GtLRunSetupAction class >> jsonType [
	^ 'session.runSetup'
]

{ #category : 'declaring' }
GtLRunSetupAction class >> outputs [
	^ #('setupResult')
]

{ #category : 'declaring' }
GtLRunSetupAction class >> parameters [
	^ {GtLActionParameter named: #setup kind: #string}
]

{ #category : 'instance creation' }
GtLRunSetupAction class >> setup: aSetupSource [
	^ self
		with: (Dictionary new
				at: 'setup' put: aSetupSource;
				yourself)
]

{ #category : 'running' }
GtLRunSetupAction >> checkIn: aContext [
	aContext target imageController canEvaluate
		ifFalse: [ ^ GtLCheckResult impossible: 'the image has no verified control channel' ].
	^ GtLCheckResult needed: 'the image answers through its control channel'
]

{ #category : 'accessing' }
GtLRunSetupAction >> intent [
	^ 'evaluates the setup source in the agent image and persists its answer on the work session, for the first prompt'
]

{ #category : 'accessing' }
GtLRunSetupAction >> label [
	^ 'Run setup in the image'
]

{ #category : 'running' }
GtLRunSetupAction >> performIn: aContext [
	"Through image.evaluate's way to the image (GtLWorkSessionImageController>>#evaluate:in:): the setup's answer comes back as text, a plain value."

	| aWorkSession aValue |
	aWorkSession := self workSessionIn: aContext.
	aValue := [ aContext target imageController
			evaluate: (GtLWorkSessionImageController textSourceOf: (self at: #setup))
			in: aContext ]
			on: Error
			do: [ :anError | self error: 'setup failed: ' , anError messageText ].
	aWorkSession persistSetupResult: aValue.
	aContext output: 'setupResult' put: aWorkSession setupResult.
	aContext message: aWorkSession setupResult
]
