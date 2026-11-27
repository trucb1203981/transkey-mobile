# Danh sách từ cho gợi ý bàn phím (DE, FR, ES, IT, PT)

`build_word_lists.py` tạo các file `words_<lang>.txt` (mỗi dòng một từ, từ phổ biến nhất đứng đầu, 12.000 từ mỗi ngôn ngữ) cho `WordSuggester` trên cả hai nền tảng:

- `android/app/src/main/assets/words_<lang>.txt`
- `ios/TransKeyKeyboard/Resources/words_<lang>.txt`

Tiếng Anh dùng `en_words.txt` có sẵn, script này không tạo lại file đó.

## Nguồn dữ liệu và giấy phép

| Nguồn | Dùng để | Giấy phép |
|---|---|---|
| [wordfreq](https://github.com/rspeer/wordfreq) (Robyn Speer) | Xếp hạng từ theo tần suất (`top_n_list`) | Dữ liệu: CC BY-SA 4.0 |
| [Leipzig Corpora Collection](https://wortschatz.uni-leipzig.de/en/download), `deu_news_2023_300K` | Khôi phục chữ hoa danh từ tiếng Đức | CC BY 4.0 |
| [Từ điển hunspell của LibreOffice](https://github.com/LibreOffice/dictionaries) (`fr`, `de_DE_frami`, `es_ES`, `it_IT`, `pt_BR`, `pt_PT`) | Loại từ viết sai chính tả, chỉ dùng lúc tạo danh sách | Theo từng từ điển (GPL/LGPL/MPL) |

Ghi nguồn hiển thị trong ứng dụng nằm ở `_registerDictionaryLicenses` trong `lib/main.dart`. Nếu đổi nguồn dữ liệu thì cập nhật cả chỗ đó. Từ điển hunspell không được đóng gói vào ứng dụng (chỉ dùng để kiểm tra lúc chạy script), nên không cần ghi ở đó.

## Tạo lại danh sách

```sh
python3 -m venv /tmp/wfenv && /tmp/wfenv/bin/pip install wordfreq spylls
curl -O https://downloads.wortschatz-leipzig.de/corpora/deu_news_2023_300K.tar.gz
tar -xzf deu_news_2023_300K.tar.gz deu_news_2023_300K/deu_news_2023_300K-sentences.txt
mkdir -p hunspell && B=https://raw.githubusercontent.com/LibreOffice/dictionaries/master
for p in fr_FR/dictionaries/fr de/de_DE_frami es/es_ES it_IT/it_IT pt_BR/pt_BR pt_PT/pt_PT; do
  for ext in dic aff; do curl -s -o "hunspell/$(basename $p).$ext" "$B/$p.$ext"; done
done
/tmp/wfenv/bin/python tools/keyboard-words/build_word_lists.py \
  --leipzig-de deu_news_2023_300K/deu_news_2023_300K-sentences.txt \
  --hunspell-dir hunspell
```

## Quy tắc lọc

- Chỉ giữ từ dài từ 2 chữ trở lên và toàn là chữ cái (bỏ số, dấu nháy như `c'est`, dấu gạch).
- Tiếng Đức: một từ được viết hoa khi dạng viết hoa xuất hiện ít nhất 3 lần và nhiều hơn dạng viết thường trong kho Leipzig. Từ đứng đầu câu không được tính, để "denn", "wer" không bị viết hoa nhầm.
- Mỗi từ phải được từ điển hunspell của ngôn ngữ đó chấp nhận. Bước này loại lỗi chính tả phổ biến trên web (`trés`, `perchè`, `tambien`, `nao`), chính tả cũ (`daß`, `idéia`), từ tiếng Anh, tiếng lóng và tên riêng viết thường. Từ chỉ được chấp nhận khi viết hoa thì giữ dạng viết hoa.
- Tiếng Đức: wordfreq đổi `ß` thành `ss` khi chuyển chữ thường (`große` thành `grosse`). Script thử khôi phục `ß` rồi mới tra từ điển, nên danh sách có `große`, `Straße`, `weiß` chứ không có `grosse`, `Strasse`.
- Không lọc theo tỉ lệ tần suất giữa các cặp chỉ khác dấu: cách đó xóa nhầm từ đúng nhưng hiếm như `él` (tiếng Tây Ban Nha), `là` (tiếng Ý), `maïs` (tiếng Pháp).

## Tiếng Uzbek (`build_uzbek_word_list.py`)

wordfreq không có dữ liệu tiếng Uzbek, nên `words_uz.txt` được đếm trực tiếp từ ba kho câu (một kho văn viết, hai kho văn nói), theo cách viết chữ Latinh hiện nay (`oʻ`, `gʻ` dùng ký tự `ʻ` U+02BB, dấu ngắt `ʼ` U+02BC).

| Nguồn | Dùng để | Giấy phép |
|---|---|---|
| [Leipzig Corpora Collection](https://wortschatz.uni-leipzig.de/en/download/Uzbek), `uzb_community_2017` (câu lấy từ Wikipedia tiếng Uzbek) | Đếm tần suất từ | CC BY 4.0 (văn bản gốc Wikipedia: CC BY-SA) |
| [Mozilla Common Voice](https://github.com/common-voice/common-voice), `server/data/uz/sentence-collector.txt` | Tần suất từ trong văn nói (lời thoại, tục ngữ, tin tức) | CC0 |
| [Uzbek Speech Corpus (USC)](https://issai.nu.edu.kz/uzbek-asr/) của ISSAI và TUIT, chỉ lấy lời chép | Tần suất từ trong văn nói | CC BY 4.0 (trang Hugging Face của ISSAI ghi MIT, nhưng trang tải chính thức, kho mã và bài báo đều ghi CC BY 4.0) |
| [uzbek-net/uz-hunspell](https://github.com/uzbek-net/uz-hunspell) (`uz_UZ`) | Loại từ viết sai, chỉ dùng lúc tạo danh sách | GPL-3.0 |

Từ điển hunspell không được đóng gói vào ứng dụng. Ghi nguồn ba kho câu nằm trong `_registerDictionaryLicenses`; ISSAI yêu cầu sản phẩm thương mại ghi đúng nguyên văn câu "Our product uses ISSAI and TUIT Uzbek Speech Corpus ...", đừng sửa câu đó.

```sh
python3 -m venv /tmp/wfenv && /tmp/wfenv/bin/pip install spylls duckdb
curl -O https://downloads.wortschatz-leipzig.de/corpora/uzb_community_2017.tar.gz
tar -xzf uzb_community_2017.tar.gz uzb_community_2017/uzb_community_2017-sentences.txt
curl -fLO https://raw.githubusercontent.com/common-voice/common-voice/154dda177b3c45db8423b4f970bd131490b224b1/server/data/uz/sentence-collector.txt
/tmp/wfenv/bin/python tools/keyboard-words/fetch_usc_text.py usc_text.txt
mkdir -p hunspell && B=https://raw.githubusercontent.com/uzbek-net/uz-hunspell/master
for ext in dic aff; do curl -s -o "hunspell/uz_UZ.$ext" "$B/uz_UZ.$ext"; done
/tmp/wfenv/bin/python tools/keyboard-words/build_uzbek_word_list.py \
  --sentences uzb_community_2017/uzb_community_2017-sentences.txt \
  --common-voice sentence-collector.txt \
  --usc usc_text.txt \
  --hunspell hunspell/uz_UZ
```

`fetch_usc_text.py` chỉ đọc cột lời chép (khoảng 5 MB), không tải 9,5 GB âm thanh. ISSAI chỉ phát hành một gói nén kèm âm thanh, nên script đọc từ bản sao cùng dữ liệu trên Hugging Face (`murodbek/uzbek-speech-corpus`, cũng ghi CC BY 4.0), ghim ở một phiên bản cố định. Tệp Common Voice cũng ghim theo một commit. Cả hai script dừng với lỗi khi một kho tải về thiếu, để danh sách trong ứng dụng không bị ghi đè bằng thứ hạng sai.

Cách trộn: điểm của một từ = một nửa tỉ lệ của nó trong Wikipedia + một nửa tỉ lệ trong văn nói (`SPOKEN_SHARE = 0.5`). Tỉ lệ trong văn nói lấy số NHỎ hơn giữa Common Voice và USC: mỗi kho trích rất dài vài cuốn tiểu thuyết, lấy số nhỏ hơn thì tên nhân vật (`Asadbek`, `Zelixon`) không chen lên trên từ thường ngày. Lời chép USC toàn chữ thường nên không tham gia quyết định viết hoa. Thử tỉ lệ khác bằng `--spoken-share 0.7 --out /tmp/thu.txt` (không ghi đè danh sách trong ứng dụng).

Quy tắc riêng:

- Mọi kiểu dấu nháy người ta gõ (`'`, `‘`, `’`, `` ` ``, `´`) được đưa về `ʻ` sau `o`/`g` và `ʼ` ở chỗ khác.
- Câu trùng nhau (sau khi che chữ số) chỉ tính một lần, vì Wikipedia tiếng Uzbek có rất nhiều bài do máy tạo theo mẫu.
- Một từ được viết hoa khi dạng viết hoa chiếm đa số ở vị trí không đứng đầu câu (`Oʻzbekiston`, `Toshkent`).
- Hạn chế đã biết: hai kho văn nói là câu để đọc thu âm (nhiều lời thoại tiểu thuyết và tục ngữ), chưa phải tin nhắn thật, nên vẫn thiếu vài câu chào hỏi kiểu chat (`qalaysiz`). Chưa tìm được kho tin nhắn tiếng Uzbek nào có giấy phép rõ ràng.
