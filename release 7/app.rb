require 'bundler/setup'
Bundler.require
require 'sinatra/reloader' if development?
require './models.rb'
require 'chartkick'
require 'caxlsx'
require 'httparty'
require 'json'
require 'dotenv/load'
require 'sinatra'
require 'line/bot'

# Dotenv.load('geminiAPIkey.env') 
require "sinatra/activerecord"
require "./models"
ENV['SSL_CERT_FILE'] = "/etc/pki/tls/certs/ca-bundle.crt"
require 'google/cloud/vision'
set :session_secret, '適当なランダム文字列'
ENV['SSL_CERT_FILE'] = "/etc/pki/tls/certs/ca-bundle.crt"
ENV['SSL_CERT_DIR']  = "/etc/ssl/certs"
configure do
  set :cache, {}
end
def get_user_state(user_id)
  UserState.find_by(user_id: user_id)&.state&.to_sym || :idle
end

def set_user_state(user_id, state, data = {})
  record = UserState.find_or_initialize_by(user_id: user_id)
  record.state = state.to_s
  record.data = data.to_json
  record.save!
end

def get_user_data(user_id)
  json = UserState.find_by(user_id: user_id)&.data
  json ? JSON.parse(json) : {}
end

def clear_user_state(user_id)
  UserState.find_by(user_id: user_id)&.destroy
end
use Rack::Session::Cookie, key: 'session_id',
                           secret: 'super_secret_key',
                           expire_after: 86400 # 1日（24時間）


Cloudinary.config do |config|
  config.cloud_name = ENV['CLOUDINARY_CLOUD_NAME']
  config.api_key = ENV['CLOUDINARY_API_KEY']
  config.api_secret = ENV['CLOUDINARY_API_SECRET']
end

ENV["GOOGLE_APPLICATION_CREDENTIALS"] = "creds.json"

  def analysis_image(file_data)
    image_annotator = Google::Cloud::Vision.image_annotator
    io = StringIO.new(file_data)
    response = image_annotator.text_detection(image: io)
    first_annotation = response.responses[0].text_annotations[0]
    bounding_poly = first_annotation.bounding_poly
    vertices = bounding_poly.vertices
  
    response
  end
  
  def client
    @client ||= Line::Bot::Client.new { |config|
      config.channel_id = ENV["LINE_CHANNEL_ID"]
      config.channel_secret = ENV["LINE_CHANNEL_SECRET"]
      config.channel_token = ENV["LINE_CHANNEL_TOKEN"]
    }
  end
  def upload_to_cloudinary(file_data)
  Cloudinary::Uploader.upload(file_data, resource_type: :auto)['secure_url']
end
  # def analysis_image(file_data)
  #     image_annotator = Google::Cloud::Vision.image_annotator
  #     # デバッグ: params[:file] の内容を出力
  #     # デバッグ: params[:file] の内容を確認
  #     temp_file_path = params[:file][:tempfile]
  #     response = image_annotator.text_detection(image: temp_file_path)
  
      
      
  #     # 一番最初の文字列の情報の塊
  #     first_annotation = response.responses[0].text_annotations[0]
  #     # 一番最初の文字列の位置情報の塊
  #     bouding_poly = first_annotation.bounding_poly
  #     # 一番最初の文字列の頂点の座標の塊
  #     vertices = bouding_poly.vertices
  #     response
  # end
  
def parse_amount(amount_text)
  # ¥ 記号とカンマを削除し、前後の空白をトリム
  clean_text = amount_text.gsub(/¥|,/, '').strip
  
  # 数値に変換（整数として処理したい場合はto_iを使うことも可能）
  amount = clean_text.to_f

  # NaN チェック
  return nil if amount.zero? && clean_text != '0' # 変換できない場合は nil を返す
  
  amount # 正しい場合は数値を返す
end
  
def go_height(text_annotations, moji)
    # テキストアノテーションをループして「合」を探す
    text_annotations.each do |annotation|
      if annotation.description == moji
        # 対象文字のbounding_polyのverticesを返す

        upperHeight = annotation.bounding_poly.vertices[0].y
        downHeight = annotation.bounding_poly.vertices[3].y
        keyWordHeight = (upperHeight + downHeight) / 2
        return keyWordHeight
      else
   
      end
    end
    nil # 見つからない場合はnilを返す
end
  
  def findGoukei(text_annotations)
    goukei_height = go_height(text_annotations, "合計")# 高さを取得
    return nil unless goukei_height # 「合」が見つからない場合は終了
  
    text_annotations.each_with_index do |annotation, i|
      # ¥ が含まれるか確認
      next unless annotation.description.match(/¥/)

      # verticesがnilでないかチェックしながら高さを取得
      text_lower_height = annotation.bounding_poly.vertices[3].y
      # 合計の高さより下にある場合
      if text_lower_height >= goukei_height
        # puts text_lower_height
        # puts 'b'
        return parse_amount(text_annotations, i) # 金額をパース
      end
    end
    nil # 見つからない場合はnilを返す
  end
  
def findGoukei(text_annotations)
  goukei_height = go_height(text_annotations, "合計") # 「合計」の高さを取得
  # puts "合計の高さ: #{goukei_height}"
  return nil unless goukei_height # 「合計」が見つからない場合は終了
  
  # text_annotations[1..]をループ処理
  text_annotations[1..].each_with_index do |annotation, i|
    next unless annotation.description.include?("¥") # ¥ が含まれるかを確認

    # puts "¥記号の位置: #{i}"
    # verticesがnilでないかチェックしながら高さを取得
    text_lower_height = annotation.bounding_poly.vertices[3].y
    # puts "¥記号の下端高さ: #{text_lower_height}"
    # puts "合計の高さ: #{goukei_height}"

    # 合計の高さより下にある場合
    if text_lower_height >= goukei_height
      # puts "該当する金額の下端高さ: #{text_lower_height}"
      target_text =  text_annotations[i+2].description 
      # puts target_text 
      return parse_amount(target_text)
    end
  end
  nil # 見つからない場合はnilを返す
end
before do

  if session[:user]
    @yu_za = session[:user]
  end

end

get '/' do
  @notice = session.delete(:notice)  
  erb :index
end

get '/group_s' do
  @notice = session.delete(:notice)  
  erb :group_s
end

get '/group_t' do
  @notice = session.delete(:notice)  
  erb :group_t
end

get '/group/:groupid/' do
  @group = Group.find_by(groupid: params[:groupid])
  
  # 月別集計用
  group_gold = @group.golds
  @monthly_data = Hash.new { |h, k| h[k] = {} }

  group_gold.each do |gold|
    next unless gold.date  # nil 対策
    ym = gold.date.strftime('%Y-%m')
    @monthly_data[ym][gold.username] ||= 0
    @monthly_data[ym][gold.username] += gold.money
  end

  @month_list = @monthly_data.keys.sort
  @current_month = params[:month] || Date.today.strftime('%Y-%m')

  # 当月の合計取得
  gold_records = group_gold.select { |g| g.date && g.date.strftime('%Y-%m') == @current_month }
  current_data = Hash.new(0)
  gold_records.each do |gold|
    current_data[gold.username] += gold.money
  end
  @monthly_data[@current_month] = current_data

  # 今月の残金処理
  nowmonth = Date.today.strftime('%Y-%m')
  if @group.plans.find_by(month: nowmonth)
    month_sum = gold_records.sum(&:money)
    month_plan = @group.plans.find_by(month: nowmonth)
    month_leftover = month_plan.budget - month_sum
    month_plan.update(leftover: month_leftover)
    @leftover = month_leftover
    @month_plans = @group.plans.order(year: :desc)
  else
    @leftover = 0
  end

  erb :main
end

get '/group/:groupid' do
  @group = Group.find_by(groupid: params[:groupid])
  # 月別集計用
  group_gold = @group.golds
  @monthly_data = Hash.new { |h, k| h[k] = {} }

  group_gold.each do |gold|
    next unless gold.date  # nil 対策
    ym = gold.date.strftime('%Y-%m')
    @monthly_data[ym][gold.username] ||= 0
    @monthly_data[ym][gold.username] += gold.money
  end
  @month_list = @monthly_data.keys.sort
  @current_month = params[:month] || Date.today.strftime('%Y-%m')
  # 当月の合計取得
  gold_records = group_gold.select { |g| g.date && g.date.strftime('%Y-%m') == @current_month }
  current_data = Hash.new(0)
  gold_records.each do |gold|
    current_data[gold.username] += gold.money
  end
  @monthly_data[@current_month] = current_data
  # 今月の残金処理
  nowmonth = Date.today.strftime('%Y-%m')
  if @group.plans.find_by(month: nowmonth)
    month_sum = gold_records.sum(&:money)
    month_plan = @group.plans.find_by(month: nowmonth)
    month_leftover = month_plan.budget - month_sum
    month_plan.update(leftover: month_leftover)
    @leftover = month_leftover
    @month_plans = @group.plans.order(year: :desc)
  else
    @leftover = 0
  end
  session[:this_month_value] = @monthly_data[@current_month]

  # puts @monthly_data[@current_month]

  # @iii = ooo
  # kigaku = @monthly_data[ooo]
  # puts kigaku
  # @kinggaku
  # puts @monthly_data
  # puts "Gold Records: #{gold_records.inspect}"  # ここでデータを確認
  # gold = Gold.find_by(id: params[:id])  # URL から ID を取得
  # nengetu = Date.parse(gold.date).strftime('%Y-%m')
  # puts @leftover
  erb :index
end
get '/group/:groupid/amount_u' do
    @group = Group.find_by(groupid: params[:groupid])
    @gold_u = @group.golds.where(check: false)  # すべての未チェックGoldを取得
    @user_totals = @gold_u.group(:username).sum(:money)
    erb :amount_u
end
get '/group/:groupid/signin' do
    @group = Group.find_by(groupid: params[:groupid])
    @notice = session.delete(:notice)  
    erb :sing_in
end

get '/group/:groupid/signup' do
    @group = Group.find_by(groupid: params[:groupid])
    @notice = session.delete(:notice)  
    erb :sing_up
end

get '/group/:groupid/receipt' do
    @group = Group.find_by(groupid: params[:groupid])
    @notice = session.delete(:notice)  
    erb :receipt
end

get '/group/:groupid/admin' do
    @group = Group.find_by(groupid: params[:groupid])
    @admin = @group.users
    alert_message = session.delete(:alert) # 1回だけ表示するメッセージ
    erb :admin,locals: { alert_message: alert_message }
end

get '/group/:groupid/amount' do
  @group = Group.find_by(groupid: params[:groupid])
  admin_user = User.find_by(id: session[:user])
  admin = @group.users.all

  if admin_user&.admin
    @determine = true
  else
    @member = "アクセスできません"
    @determine = false
  end

  keyword = params[:keyword]
  selected_year = (params[:year] || Date.today.year).to_i
  
  start_date = Date.new(selected_year, 1, 1)
  end_date   = Date.new(selected_year, 12, 31)
  
  @year = selected_year
  
  if keyword && !keyword.strip.empty?
    if keyword.match?(/\A\d+\z/)
      # 数字検索（money = ?）＋ 日付 or ユーザー名に部分一致
      @golds = @group.golds.where(
        "(money = ? AND date BETWEEN ? AND ?) OR (date BETWEEN ? AND ? AND (date::text LIKE ? OR username LIKE ?))",
        keyword.to_i,
        start_date, end_date,
        start_date, end_date,
        "%#{keyword}%",
        "%#{keyword}%"
      )
    else
      # 文字列検索（username or 日付）
      @golds = @group.golds.where(
        "date BETWEEN ? AND ? AND (date::text LIKE ? OR username LIKE ?)",
        start_date, end_date,
        "%#{keyword}%",
        "%#{keyword}%"
      )
    end
    @message = "「#{keyword}」の検索結果：#{@golds.count} 件"
  else
    @golds = @group.golds.where(date: start_date..end_date)
    @message = nil
  end

  @golds = @golds.order(id: "DESC")
  erb :amount
end

get '/group/:groupid/plan' do
  @group = Group.find_by(groupid: params[:groupid])
  @plans =  @group.plans.all
  erb :plan
end

get '/group/:groupid/year' do
  # グループを取得
  @group = Group.find_by(groupid: params[:groupid])

  # グループが見つからなければ 404 を返す
  if @group.nil?
    status 404
    return "グループが見つかりませんでした"
  end

  # 今の年を取得
  nowyear = Date.today.year
  sum = 0

  # グループに紐づく golds を取得（nil にならないが念のためガード）
  group_golds = @group.golds || []

  # その年の合計を計算
  group_golds.each do |group_gold|
    if group_gold.date && group_gold.date.year == nowyear
      sum += group_gold.money
    end
  end

  # グループに紐づくその年の YearlyPlan を探す
  year_plan = @group.yearly_plans.find_by(year: nowyear)

  if year_plan && year_plan.budget
    # 予算から使用額を引いた残りを更新
    year_leftover = year_plan.budget - sum
    year_plan.update(leftover: year_leftover)

    # 表示用の全プラン（新しい年順）
    @yearly_plans = @group.yearly_plans.order(year: :desc)
  else
    @yearly_plans = nil
  end

  # ビューを表示
  erb :year
end


get '/group/:groupid/excel' do
  @group = Group.find_by(groupid: params[:groupid])
  
  p = Axlsx::Package.new
  wb = p.workbook

  wb.add_worksheet(name: "amount") do |sheet|
    sheet.add_row ["番号", "ユーザー名", "金額"] # ヘッダー
    @group.golds.each do |gold|
      sheet.add_row [gold.id, gold.username, gold.money]
    end
  end

  content_type 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet'
  attachment "amount.xlsx"
  p.to_stream.read
end

get '/group/:groupid/c_admin' do
  @group = Group.find_by(groupid: params[:groupid])
  @current_user = User.find_by(id: session[:user])
  @admin = @group.users.all
  # puts @current_user.inspect
  if @current_user&.admin
    erb :c_admin
  else
    @alert_message = "アクセスできません"
    erb :c_admin
  end
end

get '/ninsyou' do
  erb :ninsyou
end

get '/group/:groupid/c_password' do
  @group = Group.find_by(groupid: params[:groupid])
  erb :c_password
end

get '/callback/oauth/:user_id' do
  @lineid = params[:user_id]
  erb :line
end

post '/callback' do
  body = request.body.read
  signature = request.env['HTTP_X_LINE_SIGNATURE']

  unless client.validate_signature(body, signature)
    halt 400, 'Bad Request'
  end

  events = client.parse_events_from(body)
  events.each do |event|
    case event
    when Line::Bot::Event::Follow
      user_id = event['source']['userId']
      message = {
        type: 'text',
        text: "#{request.url}/oauth/#{user_id} 上のURLから認証してください"
      }
      client.reply_message(event['replyToken'], message)

    when Line::Bot::Event::Message
      user_id = event['source']['userId']
      user = User.find_by(lineid: user_id)
      current_state = get_user_state(user_id)
      case event.type
      when Line::Bot::Event::MessageType::Text
        text = event.message['text']
        if text == '残金を教えて'
          # ユーザーが属するグループを取得してクイックリプライ表示
          quick_reply_items = user.groups.map do |group|
            {
              type: 'action',
              action: {
                type: 'message',
                label: group.groupname,
                text: "グループ:#{group.groupname}"
              }
            }
          end

          message = {
            type: 'text',
            text: 'どのグループの支出を確認しますか？',
            quickReply: {
              items: quick_reply_items
            }
          }
          client.reply_message(event['replyToken'], message)
          
        elsif text == '買い物メモ'
          quick_reply_items = user.groups.map do |group|
            {
              type: 'action',
              action: {
                type: 'message',
                label: group.groupname,
                text: "買い物グループ:#{group.groupname}"
              }
            }
          end

          message = {
            type: 'text',
            text: 'どのグループにメモを入力しますか？',
            quickReply: {
              items: quick_reply_items
            }
          }
          client.reply_message(event['replyToken'], message)
          
        elsif text == 'メモの表示'
          quick_reply_items = user.groups.map do |group|
            {
              type: 'action',
              action: {
                type: 'message',
                label: group.groupname,
                text: "買い物メモグループ:#{group.groupname}"
              }
            }
          end

          message = {
            type: 'text',
            text: 'どのグループのメモを表示しますか？',
            quickReply: {
              items: quick_reply_items
            }
          }
          client.reply_message(event['replyToken'], message)
          
        elsif text =~ /^買い物メモグループ:(.+)$/
          group_name = Regexp.last_match(1)
          group = Group.find_by(groupname: group_name)
          
          if group && group.items.any?
            item_texts = group.items.map do |item|
              "・#{item.name}（#{item.quantity}）#{item.purchased ? '✅' : ''}"
            end
            message = {
              type: 'text',
              text: "【#{group.groupname}】の買い物メモ:\n" + item_texts.join("\n")
            }
          else
            message = {
              type: 'text',
              text: "グループ「#{group_name}」の買い物メモは空です。"
            }
          end
          
          client.reply_message(event['replyToken'], message)
        elsif text =~ /^買い物グループ:(.+)$/
          group_name = $1.strip
          set_user_state(user_id, :waiting_item_input, { group_name: group_name })
          message = {
            type: 'text',
            text: "「#{group_name}」グループに追加したい買い物アイテムを送ってください。複数あれば改行やカンマで区切ってください。"
          }
          client.reply_message(event['replyToken'], message)
        
        elsif get_user_state(user_id) == :waiting_item_input
          state_data = get_user_data(user_id)
          group_name = state_data["group_name"]
          group = user.groups.find_by(groupname: group_name)
          input_text = event.message['text']
          puts "user_id=#{user_id} current_state=#{current_state} text=#{text.inspect}"
          prompt = <<~PROMPT
            以下の文章から買い物リストとして、品物の名前と個数を抽出してください。
            形式はJSONで、例：[{ "name": "りんご", "quantity": 3 }, { "name": "バナナ", "quantity": 2 }]
            文章: #{input_text}
          PROMPT
          
          response = HTTParty.post(
            "https://generativelanguage.googleapis.com/v1beta/models/gemini-2.0-flash:generateContent?key=#{ENV['geminiAPIkey']}",
            headers: { "Content-Type" => "application/json" },
            body: {
              contents: [
                {
                  parts: [
                    { text: prompt }
                  ]
                }
              ]
            }.to_json
          )
          
          result = JSON.parse(response.body)
          puts "Gemini API response body: #{response.body}"
          
          if result["candidates"] && result["candidates"][0] && result["candidates"][0]["content"] && result["candidates"][0]["content"]["parts"] && result["candidates"][0]["content"]["parts"][0]
            raw_text = result["candidates"][0]["content"]["parts"][0]["text"]
            puts "Gemini API response body: #{raw_text}"
          
            # コードブロック（```json ... ```）を除去
            clean_text = raw_text.gsub(/\A```json\s*/, '').gsub(/\s*```\s*\z/, '')
            clear_user_state(user_id) # 状態リセット
          
            begin
              items = JSON.parse(clean_text)
            rescue JSON::ParserError => e
              clear_user_state(user_id) # 状態リセット
              message = {
                type: 'text',
                text: "買い物リストの解析に失敗しました。もう一度送信してください。"
              }
              client.reply_message(event['replyToken'], message)
              next
            end
          
          else
            clear_user_state(user_id) # 状態リセット
            message = {
              type: 'text',
              text: "Gemini APIの返答が正しくありません。"
            }
            client.reply_message(event['replyToken'], message)
            next
          end
          
          items.each do |item|
            # itemが期待どおりのハッシュかチェックするのも安全策として推奨
            if item.is_a?(Hash) && item.key?("name") && item.key?("quantity")
              group.items.create(name: item["name"], quantity: item["quantity"])
              clear_user_state(user_id) # 状態リセット
            else
              puts "Warning: 不正なアイテム形式: #{item.inspect}"
            end
          end
          
          clear_user_state(user_id) # 状態リセット
          message = {
            type: 'text',
            text: "「#{group_name}」グループに買い物メモを追加しました"
          }
          client.reply_message(event['replyToken'], message)

          
          elsif text =~ /^グループ:(.+)$/
            group_name = Regexp.last_match(1)
            group = user.groups.find_by(groupname: group_name)
            temp_upload = TempUpload.find_by(user_id: user_id)
            image_path = temp_upload&.image_path
            if group && image_path.nil?
              current_month = Date.today.strftime('%Y-%m')
              gold_records = group.golds.where("TO_CHAR(date, 'YYYY-MM') = ?", current_month)
              total_money = gold_records.sum(:money)
              year_moneys = group.yearly_plans
              today_year = Date.today.year
              nowyear_money = year_moneys.find_by(year: today_year)
              clear_user_state(user_id) # 状態リセット
              message = {
                type: 'text',
                text: "【#{group.groupname}】の#{current_month}の支出合計は #{total_money}円 です。今年度の残金は#{nowyear_money.leftover}円です。"
              }
            elsif group && image_path && File.exist?(image_path) 
              puts "画像ファイル存在確認: #{File.exist?(image_path)}"
              file_data = File.read(image_path)
              temp = Tempfile.new(['upload', '.jpg'])
              temp.binmode
              temp.write(file_data)
              temp.rewind
              upload_result = Cloudinary::Uploader.upload(temp)
              image_url = upload_result['secure_url']
              response = analysis_image(file_data)
            
              kingaku = findGoukei(response.responses[0].text_annotations)
              # puts "//////////////"
            
              kokaoa = response.responses[0].text_annotations[0].description
            
              prompt = <<~PROMPT
                次のレシート情報をJSONで出力してください。
                コードブロック（```）や説明は不要です。
                出力は純粋なJSONのみでお願いします。
                時間は入れなくていいです。
                【出力形式】
                {
                  "time": "2025/04/18",
                  "total": 1430,
                  "goods":{
                    ["おにぎり",120],
                    ["お茶",100]
                    ["野菜ミックスサンド",300]
                  }
                }
              
                【レシート文字列】
                #{kokaoa}
              PROMPT
                response = HTTParty.post(
                "https://generativelanguage.googleapis.com/v1beta/models/gemini-2.0-flash:generateContent?key=#{ENV['geminiAPIkey']}",
                headers: { "Content-Type" => "application/json" },
                body: {
                  contents: [
                    {
                      parts: [
                        { text: prompt }
                      ]
                    }
                  ]
                }.to_json
              )
            
              result = JSON.parse(response.body)
              
            
                if result["candidates"] && result["candidates"][0]["content"]["parts"][0]["text"]
                  reply_text = result["candidates"][0]["content"]["parts"][0]["text"]
                  reply_text.gsub!(/```json\n/, '')
                  reply_text.gsub!(/\n```/, '')
                
                  begin
                    parsed_reply = JSON.parse(reply_text)
                    # puts parsed_reply
                    time  = parsed_reply["time"]
                    goods = parsed_reply["goods"]
                    total = parsed_reply["total"]
                
                    puts "日付: #{time}"
                    puts "商品: #{goods}"
                    puts "合計: #{total}"
                  rescue JSON::ParserError => e
                    puts "JSON解析エラー: #{e.message}"
                    reply_text = "Geminiの返信が正しいJSON形式ではありません。"
                  end
                else
                  reply_text = "エラーが発生しました: #{result["error"] ? result["error"]["message"] : "Unknown error"}"
                end
              
                if time== nil && goods == nil && total == nil
                  redirect "/group/#{group.groupid}/receipt"
                  return
                else
                  
                  # puts time
                  # puts total
                  # puts goods
                  yu_za = User.find_by(lineid: user_id)
                  yuza_f = yu_za.user
                  gold = group.golds.create(date: time, money: total, detail: goods, username: yuza_f, img_url: image_url, check: false)
                  line_goods=[]
                  goods.each do |items|
                    item = items[0]
                    price = items[1]
                    line_goods.push(items[0])
                    gold.foods.create(item: item,price: price)
                  end
                end
                temp_upload.destroy
                File.delete(image_path) if File.exist?(image_path)
                message = {
                  type: 'text',
                  text: "提出が完了しました　金額: #{total}　内容：#{line_goods}",
                }
              end
              client.reply_message(event['replyToken'], message)
        else
          # 他のテキストメッセージへの返答
          message = {
            type: 'text',
            text: '「今月の支出教えて」と送信してください。'
          }
          client.reply_message(event['replyToken'], message)
        end

      when Line::Bot::Event::MessageType::Image
        message_id = event.message['id']
        response = client.get_message_content(message_id)
        if response.is_a?(Net::HTTPSuccess)
          Dir.mkdir('tmp') unless Dir.exist?('tmp')
          filepath = "tmp/#{message_id}.jpg"
          File.open(filepath, 'wb') { |f| f.write(response.body) }
          puts "画像保存パス: #{filepath}"
      
          # TempUploadに保存（user_idで一意に管理）
          temp_upload = TempUpload.find_or_initialize_by(user_id: user_id)
          temp_upload.image_path = filepath
          temp_upload.save!
      
          # クイックリプライは変わらず
          quick_reply_items = user.groups.map do |group|
            {
              type: 'action',
              action: {
                type: 'message',
                label: group.groupname,
                text: "グループ:#{group.groupname}"
              }
            }
          end
      
          message = {
            type: 'text',
            text: 'どのグループにレシートを提出しますか？',
            quickReply: {
              items: quick_reply_items
            }
          }
          client.reply_message(event['replyToken'], message)
        end
      end
    end
end
  "OK"
end

post '/oauth/:lineid/update' do
  user = User.find_by(user: params[:l_username])
  if user && user.authenticate(params[:l_password])
     user.update(lineid: params[:lineid])      
     redirect "/ninsyou"
  else
      session[:notice] = "ユーザー名かパスワードが間違っています"
  end
 
end

post '/group_signin' do
  group = Group.find_by(groupname: params[:group_id], groupid: params[:group_path])
  if group == nil
    session[:notice] = "このグループIDかパスのどちらかが間違っています。"
    redirect "/"
  else
    redirect "/group/#{group.groupid}"
  end
end

post '/group_signup' do
  group_nil = Group.find_by(groupid: params[:new_path])
  if group_nil == nil
    group = Group.create(groupname: params[:new_id], groupid: params[:new_path])
    session[:admin] = "admin"
    redirect "/group/#{group.groupid}"
  else
    session[:notice] = "このグループID（#{params[:new_path]}）は既に存在します。"
    redirect "/"
  end
end
post '/group/:groupid/c_password' do
  group = Group.find_by(groupid: params[:groupid])
  user_password = group.users.find_by(user: params[:user])
  user_password.update(password: params[:password])
  redirect "/group/#{group.groupid}"
end

post '/group/:groupid/plan' do
  group = Group.find_by(groupid: params[:groupid])
  group.plans.create(month: params[:month], purpose: params[:purpose], budget: params[:budget], leftover: params[:budget])
  redirect "/group/#{group.groupid}"
end
# post '/group/:groupid/receipt' do
#   group = Group.find_by(groupid: params[:groupid])
#   user = User.find(session[:user])
#   file_data = params[:file][:tempfile].read

#   result = register_receipt_image(file_data, group: group, user: user)

#   if result[:success]
#     redirect "/group/#{group.groupid}"
#   else
#     @error = result[:error]
#     erb :receipt_error
#   end
# end
post '/group/:groupid/yearly_plan' do
  group = Group.find_by(groupid: params[:groupid])
  if group
    plan = YearlyPlan.create(
      group_id: group.id,
      year: params[:year].to_i,
      purpose: params[:purpose],
      budget: params[:budget].to_i,
      leftover: params[:budget].to_i
    )
  end
  redirect "/group/#{group.groupid}/year"
end

post '/group/:groupid/receipt' do
  # puts "--------------"
  group = Group.find_by(groupid: params[:groupid])
  uploaded_file = params[:file]
  file_data = uploaded_file[:tempfile].read
  temp = Tempfile.new(['upload', '.jpg'])
  temp.binmode
  temp.write(file_data)
  temp.rewind
  upload_result = Cloudinary::Uploader.upload(temp)
  image_url = upload_result['secure_url']
  response = analysis_image(file_data)

  kingaku = findGoukei(response.responses[0].text_annotations)
  # puts "//////////////"

  kokaoa = response.responses[0].text_annotations[0].description

prompt = <<~PROMPT
  次のレシート情報をJSONで出力してください。
  コードブロック（```）や説明は不要です。
  出力は純粋なJSONのみでお願いします。
  時間は入れなくていいです。
  【出力形式】
  {
    "time": "2025/04/18",
    "total": 1430,
    "goods":{
      ["おにぎり",120],
      ["お茶",100]
      ["野菜ミックスサンド",300]
    }
  }

  【レシート文字列】
  #{kokaoa}
PROMPT
response = HTTParty.post(
  "https://generativelanguage.googleapis.com/v1beta/models/gemini-2.0-flash:generateContent?key=#{ENV['geminiAPIkey']}",
  headers: { "Content-Type" => "application/json" },
  body: {
    contents: [
      {
        parts: [
          { text: prompt }
        ]
      }
    ]
  }.to_json,
)
  result = JSON.parse(response.body)
  
  if result["candidates"] && result["candidates"][0]["content"]["parts"][0]["text"]
    reply_text = result["candidates"][0]["content"]["parts"][0]["text"]
    reply_text.gsub!(/```json\n/, '')
    reply_text.gsub!(/\n```/, '')
  
    begin
      parsed_reply = JSON.parse(reply_text)
      # puts parsed_reply
      time  = parsed_reply["time"]
      goods = parsed_reply["goods"]
      total = parsed_reply["total"]
  
      puts "日付: #{time}"
      puts "商品: #{goods}"
      puts "合計: #{total}"
    rescue JSON::ParserError => e
      puts "JSON解析エラー: #{e.message}"
      reply_text = "Geminiの返信が正しいJSON形式ではありません。"
    end
  else
    reply_text = "エラーが発生しました: #{result["error"] ? result["error"]["message"] : "Unknown error"}"
  end
  
  if time== nil && goods == nil && total == nil
    redirect "/group/#{group.groupid}/receipt"
    return
  else
    yu_za = User.find_by(id: session[:user])
    yuza_f = yu_za.user
    gold = group.golds.create(date: time, money: total, detail: goods, username: yuza_f, img_url: image_url, check: false)
    goods.each do |items|
      item = items[0]
      price = items[1] 
      gold.foods.create(item: item,price: price)
    end
  end
  nengetu = Date.today.strftime('%Y-%m')
  plan_month = group.plans.find_by(month: nengetu)
  puts plan_month
  if plan_month
      plan_month.leftover -= gold.money
    plan_month.save!
    @leftover = plan_month.leftover
  end
    redirect "/group/#{group.groupid}/"
end

get '/group/:groupid/signout' do
    @group = Group.find_by(groupid: params[:groupid])
    session[:user] = nil
    redirect '/'
end

post '/group/:groupid/signup' do
  group = Group.find_by(groupid: params[:groupid])
  if session[:admin] == "admin"
    admin = true
  else
    admin = false
  end
    user = group.users.create(user: params[:user], password: params[:password], password_confirmation: params[:password_confirmation], admin: admin)
    session.delete(:admin)  
      if user.persisted?
          session[:user] = user.id
          redirect "/group/#{group.groupid}/"
      else
        session[:notice] = "パスワードが一致しません"
        redirect "/group/#{group.groupid}/signup"
      end
end

post '/group/:groupid/signin' do
    group = Group.find_by(groupid: params[:groupid])
      user = User.find_by(user: params[:user])
    if user && user.authenticate(params[:password])
        # p
        session[:user] = user.id
        redirect "/group/#{group.groupid}/"
    else
      session[:notice] = "ユーザー名かパスワードが間違っています"
        redirect "/group/#{group.groupid}/signin"
    end
end

post '/group/:groupid/amount/:id' do
  group = Group.find_by(groupid: params[:groupid])
  gold = Gold.find_by(id: params[:id])
  if gold
    new_check_value = params[:check] == "true"
    previous_check_value = gold.check
    gold.update(check: new_check_value)
    if previous_check_value == false
      message = {
       type: 'text',
       text: '返金が可能です'
      }
      user_gold = User.find_by(user: gold.username)
      line_gold = user_gold.lineid
      client.push_message(line_gold, message)
    end
  end
  redirect "/group/#{group.groupid}/amount"
end

post '/group/:groupid/c_admin/:id' do
  group = Group.find_by(groupid: params[:groupid])
  user = group.users.find_by(id: params[:id])
  if user
    admin_check = params[:check_admin] == 'true'
    user.update(admin: admin_check)
    redirect "/group/#{group.groupid}/c_admin"
  end
end

post '/group/:groupid/amount/:id/edit' do
  group = Group.find_by(groupid: params[:groupid])
  gold = group.golds.find(params[:id])
  gold.update(date: params[:date],username: params[:username],money: params[:money])
  items = params[:items]
  prices = params[:prices]
  food_ids = params[:food_ids]
  if items && prices && food_ids
    food_ids.each_with_index do |food_id, index|
      food = gold.foods.find_by(id: food_id)
      next unless food # 念のため
      new_item = items[index].to_s.strip
      new_price = prices[index].to_s.strip
      new_price = new_price.empty? ? 0 : new_price.to_i
      food.update(item: new_item, price: new_price)
    end
  end
  redirect "/group/#{group.groupid}/amount"
end

post '/group/:groupid/amount/:id/delete' do
  group = Group.find_by(groupid: params[:groupid])
  gold = group.golds.find(params[:id])
  gold.destroy
  redirect "/group/#{group.groupid}/amount"
end