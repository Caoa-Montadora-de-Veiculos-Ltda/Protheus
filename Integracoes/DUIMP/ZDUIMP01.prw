#Include "TOTVS.ch"

User  Function ZDUIMP01()

    Local _lJob      := IsBlind()
    Local _nPos      := 1 
    Local _lRet      := .T.
    Local _n1        := 1
    
    Private _lJob    := .F.
    Private _aMatriz := {"01","2010022001" }
    Private aValAtrib:= {}

    _lJob := .T.

    If _lJob  //Rodando via job.
       ConOut("["+Left(DtoC(Date()),5)+"]["+Left(Time(),5)+"][ZDUIMP01] Inicio do processamento. ")
   
        RpcSetType(3)
        RpcSetEnv(_aMatriz[1],_aMatriz[2])

        ConOut("["+Left(DtoC(Date()),5)+"]["+Left(Time(),5)+"][ZDUIMP01] Abertura da empresa. Empresa: " + cEmpAnt + " | Filial: " + cFilAnt)
	EndIf
   
   If !LockByName("ZDUIMP01",.T.,.T.)  // Garantir que o processamento seja unico
      _lRet := .F.

      For _nPos := 1 To 10             // Tentar locar por 10 segundos caso não consiga não prosseguir
            Sleep( 1000 )              // Para o processamento por 1 segundo
            If LockByName("ZDUIMP01",.T.,.T.)
               _lRet := .T.
            EndIf
      Next		

      If !_lRet
         ConOut("["+Left(DtoC(Date()),5)+"]["+Left(Time(),5)+"][ZDUIMP01] Já existe um processamento em execução, aguarde!")
      EndIf
   EndIf

   If _lRet
      ctempEK9 := GetNextAlias()

      BeginSql Alias ctempEK9
         SELECT EK9.*, EK9.R_E_C_N_O_ AS RECEK9
           FROM %table:EK9% EK9   
          WHERE EK9.EK9_FILIAL  = %xFilial:EK9%      
            AND EK9.EK9_STATUS  = '2'
            AND EK9.%notDel%     
      EndSql
      cQryA := Alltrim(GetLastQuery()[2])

      (ctempEK9)->(dbGoTop())
      nRegistr:= 0
      nTotReg := 0
      (ctempEK9)->(DbEval( {|| nTotReg++ }))

      (ctempEK9)->(dbGoTop()) 

      DbSelectArea("EK9")
      EK9->(DbSetOrder(1))

      (ctempEK9)->(DbGoTop())
      While (ctempEK9)->(!Eof())
         nRegistr++
         If nRegistr > 10
            Exit
         EndIf

         EK9->( DbGoTo( (ctempEK9)->RECEK9 ))
         If EK9->(Recno()) == (ctempEK9)->RECEK9 
            Z01IntCat()
         EndIf

         (ctempEK9)->(DbSkip())
      End-While
      (ctempEK9)->(DBCloseArea())

      If Len(aValAtrib) > 0
         cPasta   := "l:\Volumes\Personale\_Temp\" //GetTempPath()
         cArquivo := "Log_"+Right(Dtos(Date()),6)+"_"+StrTran(Time(),":","")+".csv"

         oFWriter := FWFileWriter():New(cPasta + cArquivo, .T.)

         If oFWriter:Create()
            oFWriter:Write(aValAtrib[_n1,1] +";"+ aValAtrib[_n1,2] +";"+ aValAtrib[_n1,3] + CRLF)

            For _n1 := 1 To Len(aValAtrib)
               oFWriter:Write(aValAtrib[_n1,1] +";"+ aValAtrib[_n1,2] +";"+ aValAtrib[_n1,3] + CRLF)
            Next _n1
            oFWriter:Close()
         EndIf

         If _lJob
            ConOut("["+Left(DtoC(Date()),5)+"]["+Left(Time(),5)+"][ZDUIMP01] LOG de processamento, gerado CSV em  '"+ cPasta + cArquivo +"'")
         Else

         EndIf
      EndIf

   EndIf
Return

    
/*
Função     : Z01IntCat
Objetivo   : Função chamada no menu para Integrar o catalogo de produto
Retorno    : 
Autor      : Bruno Kubagawa
Data/Hora  : Março/2023
Obs.       :
*/
Static Function Z01IntCat()

   Local cVersaoEKD := ""
   Local aArea      := {}
   Local aAreaEKD   := {}
   Local cMsgStatus

   If EK9->EK9_STATUS == "5"  //Registrado Manualmente
      If _lJob
         ConOut("["+Left(DtoC(Date()),5)+"]["+Left(Time(),5)+"][ZDUIMP01] Não é possível integrar um Catálogo de Produtos com o status 'Registrado Manualmente'")
      Else
         EasyHelp('Não é possível integrar um Catálogo de Produtos com o status "Registrado Manualmente".', "Atenção")
      EndIf
   Else
      aArea := If( !empty(alias()), getArea(), {})

      dbSelectArea("EKD")
      aAreaEKD := EKD->(getArea())
      cVersaoEKD := CPGetVersion(xFilial("EKD"),EK9->EK9_COD_I)
      EKD->(dbsetorder(1),DbSeek(xFilial("EKD")+EK9->EK9_COD_I + cVersaoEKD))

      If EKD->EKD_STATUS == "2" //Pendente Registro
         xRetVd := Z01ValidAtr(EKD->EKD_COD_I, EKD->EKD_VERSAO)

         If xRetVd[1]
            Z01Integrar()
         endIf
      else
         cMsgStatus := Z01CBSta("EKD_STATUS", EKD->EKD_STATUS)

         If _lJob
            ConOut("["+Left(DtoC(Date()),5)+"]["+Left(Time(),5)+"][ZDUIMP01] Não foi possível efetuar a integração deste Catálogo de produtos ")
         Else
            EasyHelp("Não foi possível efetuar a integração deste Catálogo de produtos.", "Atenção", "VerIfique o status do último registro no Histórico de Integração do Catálogo de Produtos." + IIF(!Empty(cMsgStatus),"( "+cMsgStatus+" )",""))
         EndIf
      EndIf
      restArea(aAreaEKD)

      If( len(aArea) > 0, restArea(aArea), nil)
   EndIf

Return( xRetVd[2] )


/*
Função     : Z01ValidAtr
Objetivo   : Valida os atributos vinculados a tabela de integração do catalogo de produto
Parâmetro  : cCodCatPrd- Código do catalogo de produto (EK9_COD_I)
             cVersao - Ultima versão do catalogo de produto (EKD_VERSAO)
Retorno    : Retorna .T. os atributos estão corretos, .F. os atributos obrigatórios estão vazio
Autor      : Bruno Kubagawa
Data/Hora  : Março/2023
Obs.       :
*/
static function Z01ValidAtr(cCodCatPrd, cVersao)

   Local lRet       := .T.
   Local aAreaEK9   := {}
   Local oModelo    := nil
   Local oModEKC    := nil
   Local cAtributos := ""
   Local aAtributos := {}
   Local lBckAltera := .T. //ALTERA


   default cCodCatPrd := EKD->EKD_COD_I
   default cVersao    := EKD->EKD_VERSAO

   dbSelectArea("EK9")
   aAreaEK9 := EK9->(getArea())

   oModelo := FwLoadModel("EICCP400")
   oModelo:SetOperation(4)
   lRet := oModelo:Activate()

   If lRet
      oModEKC := oModelo:getModel("EKCDETAIL")
      aAtributos := Z01getVazio( oModEKC, @cAtributos )

      If len(aAtributos) > 0
         lRet := .F.
         _lJob:= .T.

         If _lJob
            aadd(aValAtrib, {cCodCatPrd, cVersao, cAtributos})
         Else
            EasyHelp("Existem atributos que não foram preenchidos." ,"Favor preencher os atributos","Atenção" + ": " + cAtributos)
         EndIf

      endIf
   endIf

   ALTERA := lBckAltera
   oModelo:DeActivate()
   restArea(aAreaEK9)

return {lRet, aValAtrib}

/*
Função     : Z01getVazio
Objetivo   : Retorna os atributos que estão vazio no modelo de dados, que são obrigatórios e vigentes
Parâmetro  : oModelEKC - Modelo de dados EKCDETAIL
             cAtributos - String com todos os atributos
Retorno    : aAtributos - Array com os atributos
Autor      : Bruno Kubagawa
Data/Hora  : Março/2023
Obs.       :
*/
static function Z01getVazio( oModelEKC, cAtributos )

   Local aAtributos := {}
   Local nAtributos := 0

   Default cAtributos := ""

   For nAtributos := 1 to oModelEKC:Length()
      oModelEKC:GoLine( nAtributos )
      If !oModelEKC:IsDeleted() .and. oModelEKC:GetValue("ATRIB_OBRIG") == "1" .and. empty(oModelEKC:GetValue("EKC_VALOR")) .and. alltrim(oModelEKC:GetValue("EKC_STATUS")) == "VIGENTE"
         aAdd( aAtributos , alltrim(oModelEKC:GetValue("EKC_CODATR")) )
      EndIf
   Next

   If Len(aAtributos) > 0
      aEval( aAtributos, { |X| cAtributos += X + ', '})
      cAtributos := substr( cAtributos, 1, len(cAtributos)-2)
   EndIf

Return aAtributos


/*/{Protheus.doc} Z01Integrar
   Função para realizar a integração do operador estrangeiro com o siscomex
   @author Miguel Prado Gontijo
   @since 16/06/2020
   @version 1
   @param aCatalogos - array com o recno do catálogo de produtos a ser integrado, se vazio registra o posicionado no browse
   @return Nil
/*/
Static Function Z01Integrar(aCatalogos)

   Local lRet       := .F.
   Local cLib       := ""
   Local cVersaoEKD := ""
   Local lIntgProd  := .F.

   Default aCatalogos  := {}

   GetRemoteType(@cLib)

   If 'HTML' $ cLib
      easyhelp("Integração com Portal Único não disponível no smartclientHtml","Utilizar o smartclient aplicativo",'STR0100')
   Else

      begin sequence

         If EK9->EK9_STATUS == "4" .or. EK9->EK9_MSBLQL == "1"
            EasyHelp( StrTran("O catálogo de produto ###### está com status igual a 'Bloqueado'.","######",EK9->EK9_COD_I),'Bloqueado') // "O catálogo de produto ###### está com status igual a 'Bloqueado'."
            lRet := .F.
            break
         endIf

         // Caso não receba parâmetro faz a inclusão do registro posicionado 
         If len(aCatalogos) == 0
            cVersaoEKD := CPGetVersion(xFilial("EKD"),EK9->EK9_COD_I)
            If EKD->(dbsetorder(1),msseek(xFilial("EKD")+EK9->EK9_COD_I+cVersaoEKD))
               If EKD->EKD_STATUS $ "2|4|5"
                  aadd(aCatalogos, EKD->(recno()) )
               EndIf
            endIf
         endIf

         If len(aCatalogos) > 0

            lIntgProd := EasyGParam("MV_EIC0074",.F.,"1") == "1"
            If !lIntgProd  .and. !msgnoyes("O sistema está configurado para integração com a Base de Testes do Portal Único." + ENTER + ; 
                                           "Qualquer integração para a Base de Testes não terá qualquer efeito legal e não deve ser utilizada em um ambiente de produção." + ENTER + ; 
                                           "Para integrar com a Base Oficial (Produção) do Portal Único, altere o parâmetro 'MV_EEC0054' para 1." + ENTER +; 
                                           "Deseja Prosseguir?" ,  "Atenção" ) 
               lRet := .F.
               break
            endIf

            EECView("","Integração Catálogo de Produto" ,,,,.F.,.T., { |oLogView| lRet :=    (oLogView, aCatalogos, lIntgProd ) }, .T.)

         endIf

      end sequence

   endIf

Return lRet


/*/{Protheus.doc} Z01Sicomex
   Função que realiza a integração com o siscomex para cada item do array aCatalogos
   @author Miguel Prado Gontijo
   @since 16/06/2020
   @version 1
   /*/
Static Function Z01Sicomex(oLogView, aCatalogos, lIntgProd )

   Local lRet       := .F.
   Local lLogView   := .F.
   Local lCpoVrsAt  := .F.
   Local cURLPortal := ""
   Local nTotCat    := 0
   Local cURLAuth   := ""
   Local cURLCat    := ""
   Local cURLFbrCat := ""
   Local oEasyJS    := nil
   Local nCP        := 0
   Local nRecEK9    := 0
   Local cResult    := ""
   Local cErros     := ""
   Local cRet       := ""
   Local cJson      := ""
   Local lHasRet    := .F.
   Local aDados     := {}
   Local lIntFbrPsO := .F.
   Local cLogInteg  := ""
   Local cLogIni    := ""

   default aCatalogos  := {}
   default lIntgProd   := EasyGParam("MV_EIC0074",.F.,"1") == "1"

   begin sequence

   EKE->(dbsetorder(1))
   EK9->(dbsetorder(1))

   lLogView := valtype(oLogView) == "O"
   lCpoVrsAt := EKD->(ColumnPos("EKD_VATUAL"))
   cURLPortal := If( lIntgProd , EasyGParam("MV_EIC0072",.F.,"https://portalunico.siscomex.gov.br"), EasyGParam("MV_EIC0073",.F.,"https://val.portalunico.siscomex.gov.br") ) // Produção - portalunico.siscomex.gov.br #### Teste integrador Localhost:3001 - val.portalunico.siscomex.gov.br

   getLog( "Integração realizada no ambiente de " + If(lIntgProd, "Produção.", "Treinamento.") + ENTER, oLogView, @cLogIni) //  ###  #### 
   getLog( dToc(Date()) +  " - " + Time() + " - " + "Usuário do sistema: " + UsrFullName(retCodUsr()) + ENTER + ENTER, oLogView, @cLogIni) // 
   getLog( "Detalhes da Integração" + ": " + ENTER + ENTER, oLogView, @cLogInteg) // 
   getLog( Time() + " - " + "Início do processamento de integração do Catálogo de Produtos" + ENTER + ENTER , oLogView, @cLogInteg) // 

   nTotCat := len(aCatalogos)
   If nTotCat > 0
      cURLAuth := "/portal/api/autenticar"
      cURLCat := "/catp/api/ext/produto"
      cURLFbrCat := "/catp/api/ext/fabricante"

      oEasyJS := EasyJS():New()
      oEasyJS:cUrl := cURLPortal+cURLAuth
      oEasyJS:setTimeOut(30)
      oEasyJS:Activate(.T.)

      getLog( Time() + " - " + "Acessando o certIficado digital" + ENTER + ENTER, oLogView, @cLogInteg) // 
   endIf

   // percorre o array de catálogos a serem entregados
   for nCP := 1 to nTotCat

      // posiciona na capa do integrador
      EKD->(dbgoto(aCatalogos[nCP]))

      // se for dIferente de registrado e bloqueado
      If EKD->EKD_STATUS $ "2|4|5"

         EK9->(DbSeek(xFilial("EK9")+EKD->EKD_COD_I))
         nRecEK9 := EK9->(recno())
         cResult := ""
         cErros := ""
         cRet := ""
         aDados := {}
         lIntFbrPsO := .F.

         // Realiza a integração do operador estrangeiro
         If !IntOper(oLogView, oEasyJS, @cLogInteg)
            loop
         endIf

         getLog( Time() + " - " + "Integrando Catálogo de Produto - Código: " + alltrim(EKD->EKD_COD_I) + " / Sequência : " + EKD->EKD_VERSAO + ENTER, oLogView, @cLogInteg) //  ### 

         cJson := JsonCatProd()
         getLog( Time() + " - " + "Mensagem de envio: " + cJson + ENTER, oLogView, @cLogInteg) // 

         oEasyJS:runJSSync( Z01Auth( (cURLPortal+cURLAuth) , (cURLPortal+cURLCat) , cJson ) ,{|x| cRet := x } , {|x| cErros := x } )
         getLog( Time() + " - " + "Mensagem de retorno: " + cRet + ENTER + ENTER, oLogView, @cLogInteg) // 

         //aDados := { cSucesso, cCodigo, cVersao }
         lHasRet := retCatProd(cRet, @cErros, @aDados)

         EKD->(dbgoto(aCatalogos[nCP]))
         EK9->(dbgoto(nRecEK9))

         // caso dê tudo certo grava as informações e finaliza o registro 
         If !empty(cRet) .and. len(aDados) > 0 .and. upper(aDados[1]) == "TRUE"
            lRet := .T.               
            reclock("EKD",.F.)
            EKD->EKD_STATUS   := "1" // "Regitrado"
            EKD->EKD_IDPORT   := aDados[2]
            If lCpoVrsAt
               EKD->EKD_VATUAL   := aDados[3]
            EndIf
            EKD->EKD_DATA     := dDatabase
            EKD->EKD_HORA     := strtran(time(),":","")
            EKD->EKD_USERIN   := __cUserID
            EKD->(msunlock())

            // grava o status de registrado do catálogo de produtos
            reclock("EK9",.F.)
            EK9->EK9_STATUS   := "1"
            EK9->EK9_IDPORT   := aDados[2]
            EK9->EK9_VATUAL   := aDados[3]
            EK9->(msunlock())
         else // caso não grava o log, se não tiver ret tem algum erro.
            lRet := .F.
            reclock("EKD",.F.)
            If lHasRet
               EKD->EKD_STATUS   := "4"
            endIf
            EKD->EKD_USERIN   := __cUserID
            EKD->(msunlock())
         endIf

         // caso tenha sido integrado o catalogo de produto, realizar a vinculação ou desvinculação dos fabricantes/pais de origem se houver
         If lRet
            EKD->(dbgoto(aCatalogos[nCP]))
            lIntFbrPsO := IntFabPais(oLogView, oEasyJS, (cURLPortal+cURLAuth) , (cURLPortal+cURLFbrCat), @cLogInteg)
         endIf

         cResult := "Resultado da integração" + ": " // 
         If lRet
            cResult += If( !lIntFbrPsO, "Catálogo de Produto integrado com sucesso, porém possui pendências entre fabricantes ou países de origem relacionados.", "Sucesso" ) + ENTER + ENTER//   #### 
         else
            cResult +=  "Erro" + ENTER + ENTER //
            cResult += "Mensagem de erro" + ": " + cErros + ENTER // 
         endIf
         getLog( ENTER + cResult , oLogView)

         cLogInteg := cLogIni + cResult + cLogInteg + Time() + " - " + "Fim do processamento." // 

         EKD->(dbgoto(aCatalogos[nCP]))
         reclock("EKD",.F.)
         If lRet .and. !lIntFbrPsO
            EKD->EKD_STATUS := "5"  // 5-Registrado (pendente: fabricante/ país)
         endIf
         EKD->EKD_RETINT := cLogInteg + ENTER + ENTER + replicate("-",120) + ENTER + ENTER + EKD->EKD_RETINT 
         EKD->(msunlock())

         EK9->(dbgoto(nRecEK9))
         reclock("EK9",.F.) 
         EK9->EK9_RETINT := cLogInteg
         EK9->(msunlock())

         If( nTotCat > 1 , getLog( replicate("-",120) , oLogView), nil )

      endIf

   next
   
   getLog( Time() + " - " + "Fim do processamento.", oLogView)// 

   end sequence

return lRet


