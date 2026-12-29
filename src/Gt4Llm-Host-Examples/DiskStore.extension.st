Extension { #name : 'DiskStore' }

{ #category : '*Gt4Llm-Host-Examples' }
DiskStore >> gtlSymlink: aTargetString at: aLinkString [
	^ self
		ffiCall: #(int symlink #(String aTargetString #, String aLinkString))
		library: LibC
]
