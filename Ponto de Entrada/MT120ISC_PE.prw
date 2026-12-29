#Include "TOTVS.ch"

/*/{Protheus.doc} A120SSER
Este Ponto de Entrada tem por finalidade manipular o conteúdo do Pedido de Compras que será atualizado ao Pedido de Serviços através das variáveis aCab e aItens.
https://tdn.totvs.com/display/public/PROT/TUYGXF_DT_PONTO_ENTRADA_A120SSER
@type Function

@author Joni Lima do Carmo
@since 12/09/2019
@version P12
/*/
User Function MT120ISC()

	Local aArea       := GetArea()

   If nTipoPed == 2
      aCols[n,aScan(aHeader,{|x|UPPER(Alltrim(x[2])) == "C7_TES"})]     := SC3->C3_XTES
      aCols[n,aScan(aHeader,{|x|UPPER(Alltrim(x[2])) == "C7_XDESCL1"})] := SC3->C3_XDESCL1
      aCols[n,aScan(aHeader,{|x|UPPER(Alltrim(x[2])) == "C7_XTPPED"})]  := SC3->C3_XTPCON //Chamado 825 - 11/09/2026
      aCols[n,aScan(aHeader,{|x|UPPER(Alltrim(x[2])) == "C7_XNCM"})]    := Posicione("SB1",1,xFilial("SB1")+SC3->C3_PRODUTO,"B1_POSIPI")
      aCols[n,aScan(aHeader,{|x|UPPER(Alltrim(x[2])) == "C7_XOBSITE"})] := SC3->C3_XOBSITE
      aCols[n,aScan(aHeader,{|x|UPPER(Alltrim(x[2])) == "C7_LEGMEM1"})] := Iif(Empty(SC3->C3_XOBSITE),"BR_BRANCO","BR_VERDE")
      aCols[n,aScan(aHeader,{|x|UPPER(Alltrim(x[2])) == "C7_LEGMEM2"})] := "BR_BRANCO"
      aCols[n,aScan(aHeader,{|x|UPPER(Alltrim(x[2])) == "C7_LEGMEM3"})] := "BR_BRANCO"
      aCols[n,aScan(aHeader,{|x|UPPER(Alltrim(x[2])) == "C7_LEGMEM4"})] := "BR_BRANCO"
      aCols[n,aScan(aHeader,{|x|UPPER(Alltrim(x[2])) == "C7_CC"})]      := SC3->C3_CC
      aCols[n,aScan(aHeader,{|x|UPPER(Alltrim(x[2])) == "C7_XDESCCC"})] := Posicione("CTT",1,xFilial("CTT")+SC3->C3_CC,"CTT_DESC01")

      // Id 454 - Preenche o C7_XCODISS com o B1_CODISS do produto quando importar da SC1
      aCols[n,aScan(aHeader,{|x|UPPER(Alltrim(x[2])) == "C7_XCODISS"})] := Posicione("SB1",1,xFilial("SB1")+SC1->C1_PRODUTO,"B1_CODISS")     

      //Id 391 - Alteraçao para que o campo sempre receba o valor atual
      //SY1->(DbsetOrder(3))
      //If SY1->(DbSeek(FwXFilial("SY1") + RetCodUsr()))
      //   aCols[n, AScan(aHeader, {|header| Upper(AllTrim(header[2])) == "C7_COMPRA"})]  := AllTrim(SY1->Y1_COD)
      //   aCols[n, AScan(aHeader, {|header| Upper(AllTrim(header[2])) == "C7_GRUPCOM"})] := AllTrim(SY1->Y1_GRUPCOM)
      //   aCols[n, AScan(aHeader, {|header| Upper(AllTrim(header[2])) == "C7_XNOMCOM"})] := Upper(AllTrim(SY1->Y1_NOME))
      //Else
      aCols[n,aScan(aHeader,{|x|UPPER(Alltrim(x[2])) == "C7_COMPRA"})]  := SC3->C3_XCODCOM
      aCols[n,aScan(aHeader,{|x|UPPER(Alltrim(x[2])) == "C7_GRUPCOM"})] := SC3->C3_XGRUPCO
      aCols[n,aScan(aHeader,{|x|UPPER(Alltrim(x[2])) == "C7_XNOMCOM"})] := AllTrim(Posicione("SY1",1,xfilial("SY1")+SC3->C3_XCODCOM,"Y1_NOME"))
      //EndIf
   
      cC7_SC_XTPREQ  := SC3->C3_XTPCON
      cC7_XTPREQ     := SC3->C3_XTPCON
      cC7_XOBREQ     := SC3->C3_XOBSREQ
      cC7_ENDENT     := SC3->C3_ENDENT
      cC7_COMPENT    := SC3->C3_COMPENT
      cC7_BAIRENT    := SC3->C3_BAIRENT
      cC7_ESTENT     := SC3->C3_ESTENT
      cC7_CODMUN     := SC3->C3_CODMNU
      cC7_CEPENT     := SC3->C3_CEPENT
      cC7_CIDENT     := SC3->C3_CIDENT
      cC7_XCODREQ    := SC3->C3_XSOL
      cC7_XREQUIS    := SC3->C3_XREQUIS
      cC7_XMAILRE    := SC3->C3_XMAILRE
      cC7_XREQFON    := SC3->C3_XREQFON

      //Id 336 - ajuste do id 304
      U_ZCOMFMAIL(AllTrim(SC3->C3_XREQMAI))
      cC7_XFORMAI := Posicione("SA2", 1, FwXFilial("SA2") + cA120Forn + cA120Loj, "A2_EMAIL")
   Else
      aCols[n,aScan(aHeader,{|x|UPPER(Alltrim(x[2])) == "C7_XDESCL1"})] := SC1->C1_XDESCL1
      aCols[n,aScan(aHeader,{|x|UPPER(Alltrim(x[2])) == "C7_XTPPED"})]  := SC1->C1_XTPREQ //Chamado 825 - 11/09/2026
      aCols[n,aScan(aHeader,{|x|UPPER(Alltrim(x[2])) == "C7_XNCM"})]    := Posicione("SB1",1,xFilial("SB1")+SC1->C1_PRODUTO,"B1_POSIPI")
      aCols[n,aScan(aHeader,{|x|UPPER(Alltrim(x[2])) == "C7_XOBSITE"})] := SC1->C1_XOBSITE
      aCols[n,aScan(aHeader,{|x|UPPER(Alltrim(x[2])) == "C7_LEGMEM1"})] := Iif(Empty(SC1->C1_XOBSITE),"BR_BRANCO","BR_VERDE")
      aCols[n,aScan(aHeader,{|x|UPPER(Alltrim(x[2])) == "C7_LEGMEM2"})] := "BR_BRANCO"
      aCols[n,aScan(aHeader,{|x|UPPER(Alltrim(x[2])) == "C7_LEGMEM3"})] := "BR_BRANCO"
      aCols[n,aScan(aHeader,{|x|UPPER(Alltrim(x[2])) == "C7_LEGMEM4"})] := "BR_BRANCO"
      aCols[n,aScan(aHeader,{|x|UPPER(Alltrim(x[2])) == "C7_CC"})]      := SC1->C1_CC
      aCols[n,aScan(aHeader,{|x|UPPER(Alltrim(x[2])) == "C7_XDESCCC"})] := Posicione("CTT",1,xFilial("CTT")+SC1->C1_CC,"CTT_DESC01")
      // Id 454 - Preenche o C7_XCODISS com o B1_CODISS do produto quando importar da SC1
      aCols[n,aScan(aHeader,{|x|UPPER(Alltrim(x[2])) == "C7_XCODISS"})] := Posicione("SB1",1,xFilial("SB1")+SC1->C1_PRODUTO,"B1_CODISS")
      //Id 391 - Alteraçao para que o campo sempre receba o valor atual
      
      //Id 237 - Traz os campos C1_XMOVEST e C1_XTPSC da SC1 para o item
      //do Pedido de Compra (C7_XMOVEST/C7_XTPSC), no momento da
      //importação da Solicitação de Compra vinculada ao Pedido
      //Edson Bella 02/09/26
      aCols[n,aScan(aHeader,{|x|UPPER(Alltrim(x[2])) == "C7_XMOVEST"})] := SC1->C1_XMOVEST
      aCols[n,aScan(aHeader,{|x|UPPER(Alltrim(x[2])) == "C7_XTPSC"})]   := SC1->C1_XTPSC
      aCols[n,aScan(aHeader,{|x|UPPER(Alltrim(x[2])) == "C7_XDESATV"})] := SC1->C1_XDESATV

      //Id 391 - Alteracao para que o campo sempre receba o valor atual
      //SY1->(DbsetOrder(3))
      //If SY1->(DbSeek(FwXFilial("SY1") + RetCodUsr()))
      //   aCols[n, AScan(aHeader, {|header| Upper(AllTrim(header[2])) == "C7_COMPRA"})]  := AllTrim(SY1->Y1_COD)
      //   aCols[n, AScan(aHeader, {|header| Upper(AllTrim(header[2])) == "C7_GRUPCOM"})] := AllTrim(SY1->Y1_GRUPCOM)
      //   aCols[n, AScan(aHeader, {|header| Upper(AllTrim(header[2])) == "C7_XNOMCOM"})] := Upper(AllTrim(SY1->Y1_NOME))
      //Else
      aCols[n,aScan(aHeader,{|x|UPPER(Alltrim(x[2])) == "C7_COMPRA"})]  := SC1->C1_XCODCOM
      aCols[n,aScan(aHeader,{|x|UPPER(Alltrim(x[2])) == "C7_GRUPCOM"})] := SC1->C1_XGRUPCO
      aCols[n,aScan(aHeader,{|x|UPPER(Alltrim(x[2])) == "C7_XNOMCOM"})] := AllTrim(Posicione("SY1",1,xfilial("SY1")+SC1->C1_XCODCOM,"Y1_NOME"))
      //EndIf
      cC7_SC_XTPREQ  := SC1->C1_XTPREQ
      cC7_XTPREQ     := SC1->C1_XTPREQ
      cC7_XTPRE2     := SC1->C1_XTPREQ
      cC7_XOBREQ     := SC1->C1_XOBSREQ
      cC7_ENDENT     := SC1->C1_ENDENT
      cC7_COMPENT    := SC1->C1_COMPENT
      cC7_BAIRENT    := SC1->C1_BAIRENT
      cC7_ESTENT     := SC1->C1_ESTENT
      cC7_CODMUN     := SC1->C1_CODMUN
      cC7_CEPENT     := SC1->C1_CEPENT
      cC7_CIDENT     := SC1->C1_CIDENT
      cC7_XCODREQ    := SC1->C1_XSOL
      cC7_XREQUIS    := SC1->C1_XREQUIS
      cC7_XMAILRE    := SC1->C1_XMAILRE
      cC7_XREQFON    := SC1->C1_XREQFON

      //Id 336 - ajuste do id 304
      U_ZCOMFMAIL(AllTrim(SC1->C1_XREQMAI))
      cC7_XFORMAI := Posicione("SA2", 1, FwXFilial("SA2") + cA120Forn + cA120Loj, "A2_EMAIL")
   EndIf

   //Gap ID 051 
   u_F0105104()
   //Gap ID 051

   RestArea(aArea)

Return(NIL)
