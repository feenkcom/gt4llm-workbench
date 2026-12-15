"
I am the merge rule of every object persisted in session.json (the descriptor, its conversations and their runs): when an object writes, the value on disk wins for a key unless this object changed that key since it read it. The keys are those of the objects' dictionaries (asDictionary), never a list kept by hand, so a key added later is merged too. Values are compared as JSON, as they are on disk.
"
Class {
	#name : 'GtLPersistedMerge',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Model',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Model'
}

{ #category : 'merging' }
GtLPersistedMerge class >> disk: aDiskValue changedOver: aBaseValue keeping: aMineValue [
	"True when this object left the key as it read it and another writer changed it; a value that cannot be compared keeps this object's."

	| normalized |
	normalized := [ :aValue | NeoJSONReader fromString: (NeoJSONWriter toString: aValue) ].
	^ [ (normalized value: aMineValue) = (normalized value: aBaseValue)
		and: [ (normalized value: aDiskValue) ~= (normalized value: aBaseValue) ] ]
		on: Error
		do: [ :anError | anError return: false ]
]

{ #category : 'merging' }
GtLPersistedMerge class >> keysWhereDisk: aDiskDictionary changedOver: aBaseDictionary mine: aMineDictionary [
	"The keys whose value on disk wins; none without a base: everything of an object this one created since its read is its own."

	aBaseDictionary ifNil: [ ^ #() ].
	^ (aMineDictionary keys , aDiskDictionary keys) asSet asArray
		select: [ :aKey | 
			self
				disk: (aDiskDictionary at: aKey ifAbsent: [ nil ])
				changedOver: (aBaseDictionary at: aKey ifAbsent: [ nil ])
				keeping: (aMineDictionary at: aKey ifAbsent: [ nil ]) ]
]
