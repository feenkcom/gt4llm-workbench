"
I am the step that runs the block of a block pre-copy hook ({{gtClass:GtLBlockPreCopyHook}}) before an installation is copied: I compile the block's source and value it with the installation to copy and my step.

My record keeps the label, the block's source and the installation's path, so a plan that holds me is data. I have neither a check nor an undo: every plan that holds me runs the block, a Retry after a cut too, so a block must be safe to run again. My persisted type is preCopyHook.block.
"
Class {
	#name : 'GtLBlockPreCopyAction',
	#superclass : 'GtLAction',
	#category : 'Gt4Llm-Workbench-Image',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Image'
}

{ #category : 'declaring' }
GtLBlockPreCopyAction class >> jsonType [
	^ 'preCopyHook.block'
]

{ #category : 'instance creation' }
GtLBlockPreCopyAction class >> label: aLabel source: aBlockSource installation: aPath [
	^ self
		with: (Dictionary new
				at: 'label' put: aLabel;
				at: 'source' put: aBlockSource;
				at: 'installation' put: aPath;
				yourself)
]

{ #category : 'declaring' }
GtLBlockPreCopyAction class >> parameters [
	^ {GtLActionParameter named: #label kind: #string.
		GtLActionParameter named: #source kind: #string.
		GtLActionParameter named: #installation kind: #string}
]

{ #category : 'accessing' }
GtLBlockPreCopyAction >> intent [
	^ 'runs the pre-copy hook''s block on the installation to copy, before anything is copied'
]

{ #category : 'accessing' }
GtLBlockPreCopyAction >> label [
	^ self at: #label
]

{ #category : 'running' }
GtLBlockPreCopyAction >> performIn: aContext [
	^ (Smalltalk compiler evaluate: (self at: #source))
		value: ((self workSessionIn: aContext) workbench layout
				fileAt: (self at: #installation))
		value: aContext
]
