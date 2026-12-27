"
I am a deletion that refuses a file of a given name, as the system refuses a locked file.

I delete the entries of a folder in the order of their names, so the refusal comes at a known point, and before I refuse I run an action of the example, such as an image that dies there. Otherwise I delete as {{gtClass:GtLSafeDeletion}} does. {{gtMethod:GtLExampleInterruptingHost>>#refuse:then:}} makes me.
"
Class {
	#name : 'GtLExampleRefusingDeletion',
	#superclass : 'GtLSafeDeletion',
	#instVars : [
		'refusedName',
		'refusalAction'
	],
	#category : 'Gt4Llm-Operations-Images-Examples-Support',
	#package : 'Gt4Llm-Operations-Images-Examples',
	#tag : 'Support'
}

{ #category : 'instance creation' }
GtLExampleRefusingDeletion class >> refusing: aName then: aBlock [
	^ self new setRefusedName: aName action: aBlock
]

{ #category : 'deleting' }
GtLExampleRefusingDeletion >> delete: aFileReference [
	aFileReference basename = refusedName
		ifTrue: [ refusalAction value.
			^ self error: 'Could not delete file ' , aFileReference fullName ].
	(aFileReference isDirectory and: [ (self isLink: aFileReference) not ])
		ifTrue: [ (aFileReference children
				asSortedCollection: [ :a :b | a basename <= b basename ])
				do: [ :each | self delete: each ].
			aFileReference delete.
			^ count := self count + 1 ].
	^ super delete: aFileReference
]

{ #category : 'initialization' }
GtLExampleRefusingDeletion >> setRefusedName: aName action: aBlock [
	refusedName := aName.
	refusalAction := aBlock
]
