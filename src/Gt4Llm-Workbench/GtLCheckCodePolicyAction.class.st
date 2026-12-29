"
I am the guard of Change agent image code: I refuse a code policy that Create would refuse, before anything is changed.

I ask the chosen policy for its problems with the image's code as the workbench image knows it ({{gtMethod:GtLCodePolicy>>#problemsWith:}}) and fail with the first one; otherwise my message says what the policy will do. I change nothing, so I have no undo. {{gtClass:GtLChangeCodePolicyPlanner}} adds me.
"
Class {
	#name : 'GtLCheckCodePolicyAction',
	#superclass : 'GtLWorkSessionAction',
	#category : 'Gt4Llm-Workbench-Operations',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Operations'
}

{ #category : 'declaring' }
GtLCheckCodePolicyAction class >> jsonType [
	^ 'session.checkCode'
]

{ #category : 'declaring' }
GtLCheckCodePolicyAction class >> parameters [
	^ {GtLActionParameter named: #codePolicy kind: #json}
]

{ #category : 'accessing' }
GtLCheckCodePolicyAction >> intent [
	^ 'refuses what Create would refuse for the image''s code as the workbench image knows it; nothing is changed yet'
]

{ #category : 'accessing' }
GtLCheckCodePolicyAction >> label [
	^ 'Check the agent image code'
]

{ #category : 'running' }
GtLCheckCodePolicyAction >> performIn: aContext [
	| aWorkSession aCodePolicy |
	aWorkSession := self workSessionIn: aContext.
	aCodePolicy := (self codePolicyFrom: (self at: #codePolicy))
			ifNil: [ ^ self error: 'no agent image code chosen' ].
	(aCodePolicy problemsWith: aWorkSession agentImageCode)
		ifNotEmpty: [ :theProblems | self error: theProblems first ].
	aContext message: (aCodePolicy outcomeFor: aWorkSession agentImageCode)
]
