import SwiftUI
import PhotosUI

struct UserView: View {
    @State var selectedImage: Image? = nil
    @State var selectedItem: PhotosPickerItem?
    var body: some View {
        if let displayImage = selectedImage {
            displayImage
                .resizable()
                .frame(width: 100, height: 100)
                .overlay {
                    PhotosPicker(selection: $selectedItem,
                                 matching: .images,
                                 photoLibrary: .shared()) {
                        Image(systemName: "pencil.circle.fill")
                            .symbolRenderingMode(.multicolor)
                            .font(.system(size: 30))
                            .foregroundColor(.accentColor)
                    }
                                 .buttonStyle(.borderless)
                }
        } else {
            Color.gray
                .frame(width: 100, height: 100)
                .clipShape(Circle())
                .overlay {
                    PhotosPicker(selection: $selectedItem,
                                 matching: .images,
                                 photoLibrary: .shared()) {
                        Image(systemName: "pencil.circle.fill")
                            .symbolRenderingMode(.multicolor)
                            .font(.system(size: 30))
                            .foregroundColor(.accentColor)
                    }
                                 .buttonStyle(.borderless)
                }
        }
    }
    func loadImage(){
        guard let item = selectedItem else{return}
        item.loadTransferable(type: Data.self){ result in
            switch result{
            case.success(let data):
                if let data = data, let uiImage = UIImage(data: data) {
                    selectedImage = Image(uiImage: uiImage)
                }else{
                }
            case.failure(let error):
                print("画像の読み込みに失敗しました:\(error.localizedDescription)")
                
            }
        }
    }
}
