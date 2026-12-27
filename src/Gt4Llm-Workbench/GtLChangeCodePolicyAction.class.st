"
I am the step that writes a new agent image code policy into a work session's descriptor; the next start of its image runs with it.

My parameters are the record of the policy before (from) and after (to). My check is satisfied when the descriptor holds the new policy already. My undo is the same action with the two swapped. {{gtClass:GtLChangeCodePolicyPlanner}} adds me after its guard {{gtClass:GtLCheckCodePolicyAction}}.
"
Class {
	#name : 'GtLChangeCodePolicyAction',
	#superclass : 'GtLWorkSessionAction',
	#category : 'Gt4Llm-Workbench-Operations',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Operations'
}

{ #category : 'instance creation' }
GtLChangeCodePolicyAction class >> from: anOldRecord to: aNewRecord [
	^ self
		with: (Dictionary new
				at: 'from' put: anOldRecord;
				at: 'to' put: aNewRecord;
				yourself)
]

{ #category : 'declaring' }
GtLChangeCodePolicyAction class >> jsonType [
	^ 'session.changeCodePolicy'
]

{ #category : 'declaring' }
GtLChangeCodePolicyAction class >> parameters [
	^ {GtLParameter named: #from kind: #json.
		GtLParameter named: #to kind: #json}
]

{ #category : 'running' }
GtLChangeCodePolicyAction >> checkIn: aStep [
	(self workSessionIn: aStep) spec codePolicy asSpecDictionary = (self at: #to)
		ifTrue: [ ^ GtLCheck satisfied: 'the descriptor holds this code policy already' ].
	^ GtLCheck needed: 'the descriptor holds another code policy'
]

{ #category : 'running' }
GtLChangeCodePolicyAction >> compensationIn: aStep [
	^ self class from: (self at: #to) to: (self at: #from)
]

{ #category : 'accessing' }
GtLChangeCodePolicyAction >> intent [
	^ 'writes the code policy into the descriptor; the next start runs with it'
]

{ #category : 'accessing' }
GtLChangeCodePolicyAction >> label [
	^ 'Write session.json'
]

{ #category : 'running' }
GtLChangeCodePolicyAction >> performIn: aStep [
	| aCodePolicy |
	aCodePolicy := (self codePolicyFrom: (self at: #to))
			ifNil: [ ^ self error: 'no agent image code chosen' ].
	(self workSessionIn: aStep) changeCodePolicyTo: aCodePolicy.
	aStep message: aCodePolicy label
]
