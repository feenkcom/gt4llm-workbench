"
I am one attempt to admit one operation: what the rules of the admission read, and which rule refused it.

I hold the operation, the digest of the plan its submitter confirmed (nil when no person confirmed it), the facts of its target, read once for every rule, and the facts generation when the attempt began. The admission ({{gtClass:GtLOperationAdmission}}) asks its rules of me in their order; the first that refuses gives me its reason, the rule and the phase it was asked in ({{gtMethod:GtLAdmissionAttempt>>#refuse:by:asked:}}), which the runner copies into the operation's refused line. A preview of a plan shown is an attempt of its own ({{gtMethod:GtLOperationAdmission>>#previewOf:}}).
"
Class {
	#name : 'GtLAdmissionAttempt',
	#superclass : 'Object',
	#instVars : [
		'operation',
		'digest',
		'facts',
		'factsGeneration',
		'refusal',
		'refusingRule',
		'refusingPhase'
	],
	#category : 'Gt4Llm-Operations-Running',
	#package : 'Gt4Llm-Operations',
	#tag : 'Running'
}

{ #category : 'instance creation' }
GtLAdmissionAttempt class >> operation: anOperation confirmed: aDigestOrNil [
	^ self new setOperation: anOperation digest: aDigestOrNil
]

{ #category : 'accessing' }
GtLAdmissionAttempt >> digest [
	"The digest of the plan its submitter confirmed (GtLPlan>>#digest), or nil when no person confirmed it."

	^ digest
]

{ #category : 'accessing' }
GtLAdmissionAttempt >> facts [
	"The facts of the target, read once for every rule that reads them."

	^ facts ifNil: [ facts := self target facts ]
]

{ #category : 'accessing' }
GtLAdmissionAttempt >> factsGeneration [
	^ factsGeneration
]

{ #category : 'testing' }
GtLAdmissionAttempt >> isConfirmed [
	"Whether the submitter confirmed this very plan: its digest is the plan's."

	^ digest notNil and: [ digest = self plan digest ]
]

{ #category : 'testing' }
GtLAdmissionAttempt >> isRefused [
	^ refusal notNil
]

{ #category : 'accessing' }
GtLAdmissionAttempt >> operation [
	^ operation
]

{ #category : 'accessing' }
GtLAdmissionAttempt >> plan [
	^ operation plan
]

{ #category : 'printing' }
GtLAdmissionAttempt >> printOn: aStream [
	aStream nextPutAll: 'admission attempt of '.
	operation printOn: aStream.
	refusal
		ifNotNil: [ aStream
				nextPutAll: ', refused by ';
				nextPutAll: refusingRule name ]
]

{ #category : 'accessing' }
GtLAdmissionAttempt >> refusal [
	"Why the rule that refused me did, or nil."

	^ refusal
]

{ #category : 'refusing' }
GtLAdmissionAttempt >> refuse: aReason by: aRule asked: aPhase [
	"The first rule that refuses me, and whether it was asked #unlocked or #locked."

	refusal := aReason.
	refusingRule := aRule.
	refusingPhase := aPhase
]

{ #category : 'accessing' }
GtLAdmissionAttempt >> refusingPhase [
	^ refusingPhase
]

{ #category : 'accessing' }
GtLAdmissionAttempt >> refusingRule [
	^ refusingRule
]

{ #category : 'initialization' }
GtLAdmissionAttempt >> setOperation: anOperation digest: aDigestOrNil [
	operation := anOperation.
	digest := aDigestOrNil.
	factsGeneration := anOperation target
			ifNotNil: [ :aTarget | aTarget factsGeneration ]
]

{ #category : 'accessing' }
GtLAdmissionAttempt >> target [
	^ operation target
]
