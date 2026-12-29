"
I am the field of the Folder name section of the New session form, the last one: the name of the work session's folder; empty, the profile's naming policy names it.
"
Class {
	#name : 'GtLFolderNameFieldElement',
	#superclass : 'GtLRequestFieldElement',
	#instVars : [
		'caption',
		'editor'
	],
	#category : 'Gt4Llm-Workbench-UI',
	#package : 'Gt4Llm-Workbench',
	#tag : 'UI'
}

{ #category : 'accessing' }
GtLFolderNameFieldElement >> captionText [
	^ caption text asString
]

{ #category : 'initialization' }
GtLFolderNameFieldElement >> initialize [
	super initialize.
	caption := self newHintCaption
			id: #folderNameCaption;
			yourself.
	editor := self
			newEditor: #folderName
			onChange: [ :aString | request folderName: aString ].
	self
		addChildren: {caption.
				editor}
]

{ #category : 'updating' }
GtLFolderNameFieldElement >> refreshFields [
	caption
		text: (GtLTextStyles
				captionText: 'Folder name'
				hint: 'empty: ' , request profile namingPolicy label).
	editor text: (request folderName ifNil: [ '' ])
]

{ #category : 'accessing' }
GtLFolderNameFieldElement >> summaryIn: aRequest [
	^ aRequest folderName isEmptyOrNil
		ifTrue: [ 'from the profile: ' , aRequest profile namingPolicy label ]
		ifFalse: [ aRequest folderName ]
]
