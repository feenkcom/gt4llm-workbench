"
I am the action of a block pre-copy hook ({{gtClass:GtLBlockPreCopyHook}}).

Before an installation is copied, I compile the block's source and evaluate it with the installation to copy and my step.

My record keeps the label, the block's source and the installation's path, so a plan that holds me is data. I have neither a check nor an undo, so my step always acts and cannot be repeated safely after a cut. My persisted type is preCopyHook.block.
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
	^ {GtLParameter named: #label kind: #string.
		GtLParameter named: #source kind: #string.
		GtLParameter named: #installation kind: #string}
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
GtLBlockPreCopyAction >> performIn: aStep [
	^ (Smalltalk compiler evaluate: (self at: #source))
		value: ((self workSessionIn: aStep) workbench layout fileAt: (self at: #installation))
		value: aStep
]
