"
I keep the keys of a persisted dictionary that its reader does not know. The rule is that of GtLPersistedMerge: the known keys of an object are the keys it writes, so no list is kept by hand.
A reader keeps (unknownIn:besides:) what its own writer would not write, and the writer adds them back (add:to:) after its own keys, never over one of them. TGtLKeepsUnknownKeys applies this to a record object; GtLJsonFile to the top level of a file.
"
Class {
	#name : 'GtLPersistedKeys',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Session-Persistence',
	#package : 'Gt4Llm-Workbench-Session',
	#tag : 'Persistence'
}

{ #category : 'writing' }
GtLPersistedKeys class >> add: theUnknownKeys to: aDictionary [
	theUnknownKeys
		ifNotNil: [ theUnknownKeys
				keysAndValuesDo: [ :aKey :aValue | (aDictionary includesKey: aKey) ifFalse: [ aDictionary at: aKey put: aValue ] ] ].
	^ aDictionary
]

{ #category : 'reading' }
GtLPersistedKeys class >> unknownIn: aDictionary besides: aWrittenDictionary [
	^ self
		unknownIn: aDictionary
		besides: aWrittenDictionary
		except: #()
]

{ #category : 'reading' }
GtLPersistedKeys class >> unknownIn: aDictionary besides: aWrittenDictionary except: theReservedKeys [
	| theUnknown |
	theUnknown := OrderedDictionary new.
	aDictionary ifNil: [ ^ theUnknown ].
	aDictionary
		keysAndValuesDo: [ :aKey :aValue | 
			((aWrittenDictionary includesKey: aKey) or: [ theReservedKeys includes: aKey ])
				ifFalse: [ theUnknown at: aKey put: aValue ] ].
	^ theUnknown
]
