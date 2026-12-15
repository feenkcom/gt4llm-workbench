"
I stand for a strategy record that no loaded class reads: its type is unknown in its role, it has no type where its role needs one, it was written in a newer type version or with a type version that is not an integer, or it names a class that is not loaded. I keep the record verbatim, so writing a spec back loses nothing, and I report why as a problem. As a startup step I fail.
"
Class {
	#name : 'GtLUnresolvedStrategy',
	#superclass : 'GtLWorkbenchStrategy',
	#instVars : [
		'dictionary',
		'role',
		'reason',
		'readError'
	],
	#category : 'Gt4Llm-Workbench-Session-Model',
	#package : 'Gt4Llm-Workbench-Session',
	#tag : 'Model'
}

{ #category : 'instance creation' }
GtLUnresolvedStrategy class >> dictionary: aDictionary role: aRole reason: aSymbol [
	^ self new
		setDictionary: aDictionary
		role: aRole
		reason: aSymbol
]

{ #category : 'converting' }
GtLUnresolvedStrategy >> asSpecDictionary [
	^ dictionary copy
]

{ #category : 'testing' }
GtLUnresolvedStrategy >> isFatal [
	^ true
]

{ #category : 'testing' }
GtLUnresolvedStrategy >> isResolved [
	^ false
]

{ #category : 'accessing' }
GtLUnresolvedStrategy >> jsonType [
	^ dictionary at: 'type' ifAbsent: [ nil ]
]

{ #category : 'accessing' }
GtLUnresolvedStrategy >> label [
	reason = #unknownType
		ifTrue: [ ^ 'Unknown ' , self roleName , ' type ' , self jsonType printString ].
	reason = #noType ifTrue: [ ^ self roleName , ' record without a type' ].
	reason = #newerTypeVersion
		ifTrue: [ ^ self roleName , ' ' , self recordName printString
				, ' written in a newer format ('
				, (dictionary at: 'typeVersion' ifAbsent: [ nil ]) printString , ')' ].
	reason = #unreadableTypeVersion
		ifTrue: [ ^ self roleName , ' ' , self recordName printString
				, ' has a typeVersion that is not an integer: '
				, (dictionary at: 'typeVersion' ifAbsent: [ nil ]) printString ].
	reason = #unreadable
		ifTrue: [ ^ self roleName , ' ' , self recordName printString , ' cannot be read: '
				, readError asString ].
	reason = #otherRole
		ifTrue: [ ^ self missingClassName , ' is not a ' , self roleName ].
	^ 'Missing class ' , self missingClassName
]

{ #category : 'accessing' }
GtLUnresolvedStrategy >> missingClassName [
	^ dictionary at: 'class' ifAbsent: [ '(no class)' ]
]

{ #category : 'accessing' }
GtLUnresolvedStrategy >> problem [
	reason = #classMissing
		ifTrue: [ ^ self missingClassName , ' is not loaded in this image' ].
	^ self label
]

{ #category : 'validating' }
GtLUnresolvedStrategy >> problemsFor: aContext [
	^ {self problem}
]

{ #category : 'accessing' }
GtLUnresolvedStrategy >> readError [
	"Why the record's class could not read it (#unreadable), as the error said; else nil."

	^ readError
]

{ #category : 'initialization' }
GtLUnresolvedStrategy >> readError: aString [
	readError := aString
]

{ #category : 'accessing' }
GtLUnresolvedStrategy >> reason [
	"#unknownType, #noType, #newerTypeVersion, #unreadableTypeVersion, #unreadable (its class failed to read it: readError), #classMissing (its class key names a class that is not loaded) or #otherRole."

	^ reason
]

{ #category : 'accessing' }
GtLUnresolvedStrategy >> recordName [
	^ self jsonType ifNil: [ self missingClassName ]
]

{ #category : 'accessing' }
GtLUnresolvedStrategy >> role [
	^ role
]

{ #category : 'accessing' }
GtLUnresolvedStrategy >> roleName [
	^ role ifNil: [ 'strategy' ] ifNotNil: [ role asString ]
]

{ #category : 'running' }
GtLUnresolvedStrategy >> runIn: aStartupRun [
	self error: self problem
]

{ #category : 'initialization' }
GtLUnresolvedStrategy >> setDictionary: aDictionary role: aRole reason: aSymbol [
	dictionary := aDictionary.
	role := aRole.
	reason := aSymbol
]

{ #category : 'copying' }
GtLUnresolvedStrategy >> specCopy [
	^ (self class
		dictionary: dictionary copy
		role: role
		reason: reason)
		readError: readError;
		yourself
]

{ #category : 'validating' }
GtLUnresolvedStrategy >> typeProblem [
	^ nil
]
