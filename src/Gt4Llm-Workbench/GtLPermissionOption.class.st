"
I am one option a permission request of the agent offers, as ACP names it: its id, its name and its kind (allow_once, allow_always, reject_once or reject_always). The Permissions page shows me as a button; my id is what the answer gives back.
"
Class {
	#name : 'GtLPermissionOption',
	#superclass : 'Object',
	#instVars : [
		'id',
		'name',
		'kind'
	],
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'instance creation' }
GtLPermissionOption class >> fromDictionary: aDictionary [
	^ self new
		setId: (aDictionary at: 'id')
		name: (aDictionary at: 'name' ifAbsent: [ (aDictionary at: 'id') asString ])
		kind: (aDictionary at: 'kind' ifAbsent: [ '' ])
]

{ #category : 'accessing' }
GtLPermissionOption >> id [
	^ id
]

{ #category : 'testing' }
GtLPermissionOption >> isAllow [
	^ kind beginsWith: 'allow'
]

{ #category : 'accessing' }
GtLPermissionOption >> kind [
	"As ACP names it: allow_once, allow_always, reject_once or reject_always."

	^ kind
]

{ #category : 'accessing' }
GtLPermissionOption >> name [
	^ name
]

{ #category : 'printing' }
GtLPermissionOption >> printOn: aStream [
	aStream nextPutAll: name
]

{ #category : 'initialization' }
GtLPermissionOption >> setId: anId name: aString kind: aKind [
	id := anId.
	name := aString.
	kind := aKind
]
