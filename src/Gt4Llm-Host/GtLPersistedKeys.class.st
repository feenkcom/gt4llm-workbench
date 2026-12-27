"
I keep the keys of a persisted dictionary that its reader does not know, so that a write gives them back.

The known keys are the keys the object's own writer writes, so no list of keys is kept by hand. {{gtMethod:GtLPersistedKeys class>>#unknownIn:besides:}} answers the keys of a read dictionary that the written one lacks, and {{gtMethod:GtLPersistedKeys class>>#add:to:}} adds them after the writer's own keys, never over one of them. {{gtClass:TGtLKeepsUnknownKeys}} applies this to a record object, {{gtClass:GtLJsonFile}} to the top level of a file.
"
Class {
	#name : 'GtLPersistedKeys',
	#superclass : 'Object',
	#category : 'Gt4Llm-Host-Formats',
	#package : 'Gt4Llm-Host',
	#tag : 'Formats'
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
