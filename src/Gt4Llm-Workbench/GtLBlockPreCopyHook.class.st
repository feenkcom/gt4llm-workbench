"
I am a pre-copy hook given as the source of a block [ :aSourceDirectory :aContext | ... ], for examples and quick experiments of a client.

My record keeps my label and the block's source. Before a copy I answer one action ({{gtMethod:GtLBlockPreCopyHook>>#actionsAt:for:}}, a {{gtClass:GtLBlockPreCopyAction}}) that values the block with the installation to copy and the step. A hook without a block source is a problem of the request ({{gtMethod:GtLBlockPreCopyHook>>#problemsFor:}}). My persisted type is block.
"
Class {
	#name : 'GtLBlockPreCopyHook',
	#superclass : 'GtLPreCopyHook',
	#instVars : [
		'label',
		'source'
	],
	#category : 'Gt4Llm-Workbench-Image',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Image'
}

{ #category : 'persistence' }
GtLBlockPreCopyHook class >> jsonType [
	^ 'block'
]

{ #category : 'instance creation' }
GtLBlockPreCopyHook class >> label: aLabel source: aBlockSource [
	^ self new setLabel: aLabel source: aBlockSource
]

{ #category : 'actions' }
GtLBlockPreCopyHook >> actionsAt: aPoint for: aWorkSession [
	"Before the copy, my block as an action that compiles my source when it performs, with the installation the work session's image source copies."

	aPoint = #beforeCopy ifFalse: [ ^ #() ].
	^ {GtLBlockPreCopyAction
			label: self label
			source: source
			installation: aWorkSession spec imageSource path}
]

{ #category : 'accessing' }
GtLBlockPreCopyHook >> label [
	^ label ifNil: [ 'pre-copy hook (no label)' ]
]

{ #category : 'validation' }
GtLBlockPreCopyHook >> problemsFor: aRequest [
	source ifNil: [ ^ {'the pre-copy hook has no block source'} ].
	^ #()
]

{ #category : 'spec' }
GtLBlockPreCopyHook >> readSpecParameters: aDictionary [
	label := aDictionary at: 'label' ifAbsent: [ nil ].
	source := aDictionary at: 'source' ifAbsent: [ nil ]
]

{ #category : 'initialization' }
GtLBlockPreCopyHook >> setLabel: aLabel source: aBlockSource [
	label := aLabel.
	source := aBlockSource
]

{ #category : 'spec' }
GtLBlockPreCopyHook >> writeSpecParametersTo: aDictionary [
	aDictionary
		at: 'label' put: label;
		at: 'source' put: source
]
