"
I am the merge rule of the objects persisted in `session.json`: the value on disk wins for a key unless the writer changed that key since it read it.

The objects are the descriptor of a work session, its conversations and their runs.

Several writers of the workbench image may write one descriptor; with me none loses another's change. The keys are those of the objects' dictionaries (asDictionary), so a key added later is merged too, and values are compared as JSON, as they are on disk ({{gtMethod:GtLPersistedMerge class>>#keysWhereDisk:changedOver:mine:}}). An object made since the read has no base, so all of it is its own. {{gtMethod:GtLWorkSessionDescriptorFile>>#mergeFrom:}} applies me.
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
	normalized := [ :aValue | GtLCanonicalJson read: (GtLCanonicalJson lineOf: aValue) ].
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
