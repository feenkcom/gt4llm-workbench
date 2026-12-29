Extension { #name : 'DiskStore' }

{ #category : '*Gt4Llm-Workbench-Examples' }
DiskStore >> gtlCopyLink: aSourcePath to: aTargetPath [
	(self
		gtlSymlink: (self gtlLinkTargetOf: aSourcePath)
		at: (self stringFromPath: aTargetPath)) = 0
		ifFalse: [ self error: 'could not copy the link ' , (self stringFromPath: aSourcePath) ]
]

{ #category : '*Gt4Llm-Workbench-Examples' }
DiskStore >> gtlCopyPermissionsFrom: aSourcePath to: aTargetPath [
	self
		file: aTargetPath
		posixPermissions: (self permissions: aSourcePath) posixPermission
]

{ #category : '*Gt4Llm-Workbench-Examples' }
DiskStore >> gtlMakeExecutable: aPath [
	self file: aPath posixPermissions: 8r755
]
