"
I stand for a persisted typed record that no loaded class reads.

I keep the record verbatim, so writing a file back loses nothing, and I say why as a problem ({{gtMethod:GtLUnresolvedRecord>>#reason}}): its type is unknown in its role or named by two classes, it has no type where its role needs one, it is of a newer or unreadable type version, its class failed to read it, or it names a class that is not loaded. {{gtClass:GtLRecordTypes}} makes me. A role whose records must be of its own kind stands for me with its own record ({{gtMethod:GtLTypedRecord class>>#unresolvedRecord:}}): an action is a {{gtClass:GtLUnresolvedAction}} over me.
"
Class {
	#name : 'GtLUnresolvedRecord',
	#superclass : 'GtLTypedRecord',
	#instVars : [
		'dictionary',
		'role',
		'reason',
		'readError'
	],
	#category : 'Gt4Llm-Operations-Records',
	#package : 'Gt4Llm-Operations',
	#tag : 'Records'
}

{ #category : 'instance creation' }
GtLUnresolvedRecord class >> dictionary: aDictionary role: aRole reason: aSymbol [
	^ self new
		setDictionary: aDictionary
		role: aRole
		reason: aSymbol
]

{ #category : 'converting' }
GtLUnresolvedRecord >> asSpecDictionary [
	^ dictionary copy
]

{ #category : 'testing' }
GtLUnresolvedRecord >> isFatal [
	^ true
]

{ #category : 'testing' }
GtLUnresolvedRecord >> isResolved [
	^ false
]

{ #category : 'accessing' }
GtLUnresolvedRecord >> jsonType [
	^ dictionary at: 'type' ifAbsent: [ nil ]
]

{ #category : 'accessing' }
GtLUnresolvedRecord >> label [
	reason = #unknownType
		ifTrue: [ ^ 'Unknown ' , self roleName , ' type ' , self jsonType printString ].
	reason = #duplicateType
		ifTrue: [ ^ self roleName , ' type ' , self jsonType printString
				, ' is named by more than one class' ].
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
GtLUnresolvedRecord >> missingClassName [
	^ dictionary at: 'class' ifAbsent: [ '(no class)' ]
]

{ #category : 'accessing' }
GtLUnresolvedRecord >> problem [
	reason = #classMissing
		ifTrue: [ ^ self missingClassName , ' is not loaded in this image' ].
	^ self label
]

{ #category : 'validating' }
GtLUnresolvedRecord >> problemsFor: aContext [
	^ {self problem}
]

{ #category : 'accessing' }
GtLUnresolvedRecord >> readError [
	"Why the record's class could not read it (#unreadable), as the error said; else nil."

	^ readError
]

{ #category : 'initialization' }
GtLUnresolvedRecord >> readError: aString [
	readError := aString
]

{ #category : 'accessing' }
GtLUnresolvedRecord >> reason [
	"#unknownType, #duplicateType (two classes of the role name its type), #noType, #newerTypeVersion, #unreadableTypeVersion, #unreadable (its class failed to read it: readError), #classMissing (its class key names a class that is not loaded) or #otherRole."

	^ reason
]

{ #category : 'accessing' }
GtLUnresolvedRecord >> recordName [
	^ self jsonType ifNil: [ self missingClassName ]
]

{ #category : 'accessing' }
GtLUnresolvedRecord >> role [
	^ role
]

{ #category : 'accessing' }
GtLUnresolvedRecord >> roleName [
	^ role ifNil: [ 'record' ] ifNotNil: [ role asString ]
]

{ #category : 'initialization' }
GtLUnresolvedRecord >> setDictionary: aDictionary role: aRole reason: aSymbol [
	dictionary := aDictionary.
	role := aRole.
	reason := aSymbol
]

{ #category : 'copying' }
GtLUnresolvedRecord >> specCopy [
	^ (self class
		dictionary: dictionary copy
		role: role
		reason: reason)
		readError: readError;
		yourself
]

{ #category : 'validating' }
GtLUnresolvedRecord >> typeProblem [
	^ nil
]
