"
I am the step of a block image source ({{gtClass:GtLBlockImageSource}}): I compile the block's source when I perform and value it with the installation folder and my step.

My record holds the label and the block's source, not the image source's record, so I refuse what my superclass reads from that record ({{gtMethod:GtLBlockImageSourceAction>>#imageSource}}); I am made with {{gtMethod:GtLBlockImageSourceAction class>>#label:source:}}. My persisted type is imageSource.block.
"
Class {
	#name : 'GtLBlockImageSourceAction',
	#superclass : 'GtLImageSourceAction',
	#category : 'Gt4Llm-Workbench-Image',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Image'
}

{ #category : 'declaring' }
GtLBlockImageSourceAction class >> jsonType [
	^ 'imageSource.block'
]

{ #category : 'instance creation' }
GtLBlockImageSourceAction class >> label: aLabel imageSource: anImageSource [
	"I hold no image source record: label:source:."

	^ self shouldNotImplement
]

{ #category : 'instance creation' }
GtLBlockImageSourceAction class >> label: aLabel source: aBlockSource [
	"aBlockSource is the Smalltalk source of the client's block, as source is for every action that runs Smalltalk (GtLEvaluateInImageAction, GtLBlockPreCopyAction); I hold no image source record."

	^ self
		with: (Dictionary new
				at: 'label' put: aLabel;
				at: 'source' put: aBlockSource;
				yourself)
]

{ #category : 'declaring' }
GtLBlockImageSourceAction class >> parameters [
	^ {GtLActionParameter named: #label kind: #string.
		GtLActionParameter named: #source kind: #string}
]

{ #category : 'accessing' }
GtLBlockImageSourceAction >> imageSource [
	"I hold no image source record; my step runs the client's block (performIn:)."

	^ self shouldNotImplement
]

{ #category : 'accessing' }
GtLBlockImageSourceAction >> intent [
	^ 'runs the source''s own block on the installation folder'
]

{ #category : 'running' }
GtLBlockImageSourceAction >> performIn: aContext [
	^ (Smalltalk compiler evaluate: (self at: #source))
		value: ((self workSessionIn: aContext) installationIn: aContext) directory
		value: aContext
]
