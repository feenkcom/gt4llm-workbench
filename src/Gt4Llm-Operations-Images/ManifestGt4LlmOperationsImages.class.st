"
Operations on GT images and their installations, built on {{gtPackage:Gt4Llm-Operations}}.

The installation actions download a verified file ({{gtClass:GtLDownloadAction}}), check the free disk space ({{gtClass:GtLCheckDiskSpaceAction}}), create folders that only their marker lets an undo delete ({{gtClass:GtLMarkedFolderAction}}, {{gtClass:GtLFolderMarker}}), and move folders to a trash instead of deleting them ({{gtClass:GtLMoveToTrashAction}}). The image actions ({{gtClass:GtLImageAction}}) start an image, evaluate source in it, interrupt it and stop it. They do this through the image controller ({{gtClass:GtLImageController}}) of a target that holds one image ({{gtClass:GtLImageOperationTarget}}). The examples are in `Gt4Llm-Operations-Images-Examples`.
"
Class {
	#name : 'ManifestGt4LlmOperationsImages',
	#superclass : 'PackageManifest',
	#category : 'Gt4Llm-Operations-Images-Manifest',
	#package : 'Gt4Llm-Operations-Images',
	#tag : 'Manifest'
}
