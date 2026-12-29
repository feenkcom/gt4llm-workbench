"
I am an action whose record no loaded class reads: of a type of a package that is not loaded, of a newer type version, or one its class failed to read.

I keep the record as it is ({{gtMethod:GtLUnresolvedAction>>#unresolved}}, a {{gtClass:GtLUnresolvedRecord}}) and show it, so a plan or journal read back loses nothing. My check is impossible, so I am never performed: a step of mine fails without acting, and stops its plan unless it is best effort.
"
Class {
	#name : 'GtLUnresolvedAction',
	#superclass : 'GtLAction',
	#instVars : [
		'record',
		'unresolved'
	],
	#category : 'Gt4Llm-Operations-Records',
	#package : 'Gt4Llm-Operations',
	#tag : 'Records'
}

{ #category : 'instance creation' }
GtLUnresolvedAction class >> record: aDictionary [
	"A record of the role action that names no type, or a type no action reads."

	^ self
		unresolved: (GtLUnresolvedRecord
				dictionary: aDictionary
				role: #action
				reason: ((aDictionary at: 'type' ifAbsent: [ nil ]) isString
						ifTrue: [ #unknownType ]
						ifFalse: [ #noType ]))
]

{ #category : 'persistence' }
GtLUnresolvedAction class >> typeProblem [
	"I keep a record no loaded class reads; I am never written under a type of my own."

	^ nil
]

{ #category : 'instance creation' }
GtLUnresolvedAction class >> unresolved: anUnresolvedRecord [
	^ self new setUnresolved: anUnresolvedRecord
]

{ #category : 'converting' }
GtLUnresolvedAction >> asRecord [
	^ GtLCanonicalJson canonical: record
]

{ #category : 'converting' }
GtLUnresolvedAction >> asSpecDictionary [
	^ unresolved asSpecDictionary
]

{ #category : 'running' }
GtLUnresolvedAction >> checkIn: aContext [
	^ GtLCheckResult
		impossible: (unresolved reason = #unknownType
				ifTrue: [ 'no loaded action reads the type '
						, (record at: 'type' ifAbsent: [ '?' ]) printString ]
				ifFalse: [ unresolved problem ])
]

{ #category : 'testing' }
GtLUnresolvedAction >> isResolved [
	^ false
]

{ #category : 'accessing' }
GtLUnresolvedAction >> label [
	^ record at: 'label' ifAbsent: [ unresolved label ]
]

{ #category : 'accessing' }
GtLUnresolvedAction >> missingClassName [
	^ unresolved missingClassName
]

{ #category : 'running' }
GtLUnresolvedAction >> performIn: aContext [
	^ self error: self label , ' cannot run'
]

{ #category : 'accessing' }
GtLUnresolvedAction >> problem [
	^ unresolved problem
]

{ #category : 'validating' }
GtLUnresolvedAction >> problemsFor: aContext [
	^ unresolved problemsFor: aContext
]

{ #category : 'accessing' }
GtLUnresolvedAction >> readError [
	^ unresolved readError
]

{ #category : 'initialization' }
GtLUnresolvedAction >> readError: aString [
	unresolved readError: aString
]

{ #category : 'accessing' }
GtLUnresolvedAction >> reason [
	^ unresolved reason
]

{ #category : 'accessing' }
GtLUnresolvedAction >> role [
	^ unresolved role
]

{ #category : 'accessing' }
GtLUnresolvedAction >> roleName [
	^ unresolved roleName
]

{ #category : 'initialization' }
GtLUnresolvedAction >> setUnresolved: anUnresolvedRecord [
	unresolved := anUnresolvedRecord.
	record := anUnresolvedRecord asSpecDictionary
]

{ #category : 'copying' }
GtLUnresolvedAction >> specCopy [
	^ self class unresolved: unresolved specCopy
]

{ #category : 'accessing' }
GtLUnresolvedAction >> unresolved [
	"The unresolved record I stand for, which says why no class reads me."

	^ unresolved
]
