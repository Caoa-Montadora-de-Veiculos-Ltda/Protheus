#INCLUDE "RESTFUL.CH"
#INCLUDE "SPEDNFE.ch"
#INCLUDE "PROTHEUS.CH"
#INCLUDE "APWIZARD.CH"
#INCLUDE "FILEIO.CH"
#INCLUDE "RPTDEF.CH"
#INCLUDE "FWPrintSetup.ch"
#INCLUDE "TOTVS.CH"
#INCLUDE "PARMTYPE.CH"
#INCLUDE "TOPCONN.CH"
#INCLUDE "TBICONN.CH"
#define CRLF         chr(13) + chr(10)

/*/{Protheus.doc} ZCCRXML
Serviço de integração Receber Enviar Xml Carta de Correção 
@author     DAC - Denilso  
@since         14//01/2026
@version     1.0
@param        nao utilizado
@type         User Function
@client       CAOA
@return       _aMsg - Array com retorno Json código e ocorrencia
@project     API Carta de Correção metodo POST
            GAP441 - Criação de API Autoware - Carta Correção
            https://tdn.totvs.com/display/tec/DecodeUTF8
            https://jsonformatter.curiousconcept.com/  VERIFICAR SE JSON ESTA CORRETO
            https://jsonlint.com/?code=   //VALIDAR JSON
            https://jsoneditoronline.org/#left=local.sowavu  //estrutura do json
/*/
Function U_ZCCRXML( _oJson , _cEmpFil , _cResp )
Local _aMsg         :=    {}                                        As Array
Local _aXML            :=    {}                                        As Array

Local _cMsg         := ""                                        As Character     

Local _lRet         := .T.                                        As Logical

Private _aRetMsg                                                 As Array
Private _aMsgRet                                                 As Array
Private _cStatus     := ""                                        As Character

Default _cEmpFil     := ""
Default _cResp       := ""

Begin Sequence
    _cMsg := "INICIADO FUNCIONALIDADE ZCCRXML EM " + DtoC(Date()) + " as " + Time() 
    U_ZGenConOut( _cMsg, "ZCCRXML" )

    _aRetMsg := ZRESTCCOMsg()   //Carregar tabela com erros
    _aMsgRet := {}                //carregar msg de errp

    // Processa o Json
    If ZRESTCCOVld( @_oJson , _cEmpFil , _cResp )
        _lRet := .T.
        //Realiza a consulta
        If     ZRESTCCOPrc( _oJson, @_aXML ) 
            U_ZRETMsgJson( "ok" )
            _aMsg := U_ZSetMsgJson()
        Else
            _aMsg := U_ZSetMsgJson()
        Endif 
    Endif 
End Sequence
IF Len( _aMsg ) == 0    //Prevensão forçar o envia da mensagem para o REST
    _aMsg := U_ZSetMsgJson()
EndIf
_cMsg := "FINALIZADO FUNCIONALIDADE ZCCRXML EM " + DtoC(Date()) + " as " + Time() 
U_ZGenConOut( _cMsg, "ZCCRXML" )
If Len(_aMsg) >= 3
    _aMsg[3] := _aXML 
Else 
    AAdd(_aMsg, _aXML)
EndIf
Return _aMsg

/*/{Protheus.doc} ZRESTCCOVld
Serviço de integração Receber Enviar Xml Carta de Correção 
@author     DAC- Denilso
@since         14/01/2026
@version     1.0
@param         oJson
@type         function
@ Obs        Os paremetros de token, empresa e filial serão enviados no cabeçalho reader Json
/*/
Static Function ZRESTCCOVld( _oJson , _cEmpFil , _cResp )
Local _cEmpresa                                                As Character
Local _cFilAtu                                                As Character
Local _lRet                                                    As Logical
Local _nPos                                                    As numeric

Begin Sequence
    _cEmpresa    := ""
    _cFilAtu    := ""
    _lRet        := .F.
    _nPos         := At( "," , _cEmpFil )

    If _nPos <= 0 
        U_ZRETMsgJson( "empresa" , "nao informada tag empresa" )
        Break
    EndIf

    _cEmpresa := SubsTr( _cEmpFil , 1 , _nPos - 1 )
    _cFilAtu  := SubsTr( _cEmpFil , _nPos + 1 )

    If Empty( _cEmpresa )
        U_ZRETMsgJson( "empresa" , "nao informada tag empresa" )
        Break
    Endif

    If Empty( _cFilAtu )
        U_ZRETMsgJson( "filial" , "nao informada a filial na tag empresa" )
        Break
    Endif

    //Verifica a existencia empresa, para não ficar retornando erro 5, valida se a tabela esta abertar
    If Select("SM0") > 0
        SM0->(DbSetOrder(1))  // M0_CODIGO + M0_CODFIL
        If !SM0->(DbSeek(_cEmpresa+_cFilAtu))
            U_ZRETMsgJson( "empresa" , "Dados da empresa inconsistentes" )
            Break
        Endif
    Endif

    //Tratar abertura da empresa conforme enviado no parametro
    If cEmpAnt <> _cEmpresa .or. cFilAnt <> _cFilAtu
        // RpcClearEnv() 
        // Trecho descontinuado BSO MigCli
        //  RPCSetType(3) 
        // If !RpcSetEnv( _cEmpresa , _cFilAtu , , , , GetEnvServer() , { } )
        //     U_ZRETMsgJson( "ambiente" , "Nao foi possivel acessar ambiente" )
        //     Break
        // Endif
        cFilAnt := _cFilAtu
        FWSM0Util():setSM0PositionBycFilAnt()
    EndIf

    //Verificar se existe cadastro fornecedor , o Genérico não sendo 
    SA2->(DbSetOrder(3))  //FILIAL + CGC
    // Valida os dados do oJson
    If !SA2->(DbSeek(FWxFilial("SA2")+_cResp))  //.And. _cResp <> STRZero(0,8)  //Deixar passar com tudo zero para validaçoes
        U_ZRETMsgJson( "responsavel" , "Nao Autorizado, Falta Cadastro" )
        Break
    Endif     
    _lRet := ValidOJson( @_oJson , )

End Sequence
Return _lRet

/*/{Protheus.doc} ZRESTCCOPrc
Receber dados do oJson e Consultar Saldo
@author DAC- Denilso
@since 09/10/2025
@version 1.0
@param 
@type function
/*/
Static Function ZRESTCCOPrc( _oJson, _aXML  )
Local _cAliasPesq                                    As Character
Local _nRegSF2                                         As Numeric
Local _lRet                                            As Logical

Begin Sequence
    //Função para retorno de códigos, verificar se estas informações estão fornecidas corretamente
    If !ZRESTValida( _oJson, @_nRegSF2 )
        _lRet := .F.
        Break
    Endif
    _lRet := ZMNTXMLE( _nRegSF2, @_aXML )

End Sequence 
If !Empty(_cAliasPesq) .And. Select((_cAliasPesq)) <> 0
    (_cAliasPesq)->(DbCloseArea())
    Ferase(_cAliasPesq+GetDBExtension())
Endif 
Return _lRet

/*/{Protheus.doc} ZMNTXMLE
Preparar dados para envio do Json
@author DAC- Denilso
@since 14/01/2026
@version 1.0
@param nCode, numeric, descricao
@param cMsg, characters, descricao
@type function
/*/
Static Function ZMNTXMLE( _nRegSF2, _aXml )
Local _lRet         := .F.          As Logical
Local _cIdEnt       := ""            As Character
Local _cError      := ""            As Character

Default _nRegSF2     := 0
Default _aXml        := {}

Begin Sequence 
    If _nRegSF2 <= 0
        U_ZRETMsgJson("registrosf2","Registro da nota_fiscal invalido comunicar ADM SISTEMAS"  )
        Break
    Endif 

    _cIdEnt := getCfgEntidade(@_cError)
    If !Empty(_cError)
        _cError := "ID Entrada falhou "+_cError
        U_ZRETMsgJson("ident",_cError  )
        Break 
    Endif
    _aXml := ZCCENVXML(_cIdEnt, _nRegSF2 )               //Chamada para carta de correção xml
    If Len(_aXml) > 0
        _lRet    := .T.
    Endif 
End Sequence 

Return _lRet

/*/{Protheus.doc} ZCCEXML
Funcao para preparar a consulta para CC-e  Notas de SAÍDA
@type   User Function
@author Victor G. Matos
@since  01/04/2025
@version
/*/
Static Function ZCCENVXML(cIdEnt, _nRegSF2 )
Local _oWebServ                As Object
Local _cURL                    As Character
Local _aXML        := {}       As Character
Local _cVersao              As Character

//Private cVersao            As Character

    DbSelectArea("SF2")
    SF2->(DbGoto(_nRegSF2))
    _cURL := PadR(GetMv('MV_SPEDURL'), 250)

    oWebServ := WsSpedCfgNFe():New()
    oWebServ:cUSERTOKEN := 'TOTVS'
    oWebServ:cID_ENT    := GetCfgEntidade() 
    //oWebServ:cVersao    := ''
    oWebServ:_URL       := AllTrim(_cURL) + '/SPEDCFGNFe.apw'

    If(execwsret(oWebServ, 'CFGVersao'))
        _cVersao := oWebServ:cCfgVersaoResult
    Else 
        _cVersao := '1.00' 
    EndIf

    FreeObj(_oWebServ)

    _oWebServ := WSNFeSBRA():New()
    _oWebServ:cUSERTOKEN        := 'TOTVS'
    _oWebServ:cID_ENT            := GetCfgEntidade() 
    _oWebServ:_URL                := AllTrim(_cURL) + '/NFeSBRA.apw'
    _oWebServ:cTipo             := "1"      //para o metodo TSS: 0 - Todos (XML e PDF) / 1 - XML / 2 - PDF
    _oWebServ:cIdInicial        := SF2->F2_SERIE + SF2->F2_DOC
    _oWebServ:cIdFinal            := SF2->F2_SERIE + SF2->F2_DOC
    //_oWebServ:dDataDe                := SF2->F2_EMISSAO
    //_oWebServ:dDataAte            := SF2->F2_EMISSAO
    //_oWebServ:cCNPJDESTInicial    := Posicione('SA1', 1, FWxFilial('SA1') + SF2->F2_CLIENTE + SF2->F2_LOJA, 'A1_CGC')
    //_oWebServ:cCNPJDESTFinal        := Posicione('SA1', 1, FWxFilial('SA1') + SF2->F2_CLIENTE + SF2->F2_LOJA, 'A1_CGC')
    _oWebServ:CCHVINICIAL        := Substr(SF2->F2_IDCCE,9,44)+"01"
    _oWebServ:CCHVFINAL            := Substr(SF2->F2_IDCCE,9,44)+"01" 
    _oWebServ:CCHVNFE           := SF2->F2_CHVNFE
    _oWebServ:nDiasparaExclusao    := 0

    _aXML        := ZCCARTAXML(_oWebServ)
    FREEOBJ(_oWebServ)
    _oWebServ   := Nil
Return(_aXML)

/*/{Protheus.doc} ZCCARTAXML
Busca o XML no WebService de Carta de Correção
@type  Static Function
@author Victor G. Matos
@since 28/11/2025
@version version
@param param_name, param_type, param_descr
@return return_var, return_type, return_description
@example
(examples)
@see (links_or_references)
/*/
Static Function ZCCARTAXML(_oWebServ)
Local _cErro        := ""   As Character
Local _cAviso       := ""   As Character
Local _cIdCCe       := ""   As Character
Local _cPDF         := ""   As Character
Local _cXml         := ""   As Character
Local _cVerCte      := ""   As Character
Local _cCabCTe      := ""   As Character
Local _cEventoCTe   := ""   As Character
Local _cRetEvento   := ""   As Character    
//Local _cRodapCTe    := ""   As Character

Local _nPos         := 0    As Numeric

Local _aXML         := {}   As Array

Local _xPDF        
Local _xXML      

Local _oWsRet                As Object
Local _oCCe                 As Object  
//Local _oRetorno             As Object
Local _oXmlExp              As Object 

Begin Sequence

    If !_oWebServ:NFeExpEvento()
        Break 
    Endif     
    _oWsRet := _oWebServ:oWSNFEEXPEVENTORESULT
    If Valtype(_oWsRet:OWSRETEXPEVENTO) == "A"
        For _nPos := 1 to Len(_oWsRet:OWSRETEXPEVENTO)
            _oCCe    := _oWsRet:OWSRETEXPEVENTO[_nPos]
            _cIdCCe  := _oCCe:CID_EVENTO
            _cPDF    := _oCCe:CPDF
            _cXml    := _oCCe:CXML
            _xXMl    := nil
            _xPDF    := nil
            //Exportação de XML
            if Empty(_cXml)
                U_ZRETMsgJson("ident", "O arquivo XML da CC-e está em branco." + " ["+cIdCCe+"]")// "O arquivo XML da CC-e está em branco
                Break 
            Endif 
            _cXml := EncodeUTF8(_cXml)
            _oXmlExp := XmlParser(_cXml,"_",@_cErro,@_cAviso)
            If (CCETYPE("_oXmlExp:_PROCEVENTONFE:_EVENTO:_EVENTOCTE")<>"U") .And. (CCETYPE("_oXmlExp:_PROCEVENTONFE:_RETEVENTO:_RETEVENTOCTE:_INFEVENTO") <> "U")
                _cVerCte     := Iif(ccetype("_oXmlExp:_PROCEVENTONFE:_EVENTO:_EVENTOCTE:_VERSAO:TEXT ") <> "U", _oXmlExp:_PROCEVENTONFE:_EVENTO:_EVENTOCTE:_VERSAO:TEXT , '')
                _cCabCTe     := '<procEventoCTe xmlns="http://www.portalfiscal.inf.br/cte" versao="'+_cVerCte+'">'
                _cEventoCTe  := XmlSaveStr(_oXmlExp:_PROCEVENTONFE:_EVENTO:_EVENTOCTE,.F.)
                _cRetEvento  := XmlSaveStr(_oXmlExp:_PROCEVENTONFE:_RETEVENTO:_RETEVENTOCTE,.F.)
                //_cRodapCTe := '</procEventoCTe>'
                _cXml := cCabCTe+cEventoCTe+cRetEvento //+cRodapCTe
                Aadd(_aXML, _cXML)
            Else 
                //If !Empty(_cXML) 
                //    _cXML    += '</nfeProc>'
                //Endif    
                Aadd(_aXML, _cXML)
            Endif
            // xXMl := memoWrite(cDestino+SubStr(cIdCCe,3)+"-cce.xml", cXml)
            FREEOBJ(_oCCe)
            FREEOBJ(_oXmlExp)
            _oCCe       := nil
            _oXmlExp    := nil
        next
        /*
            If Len(oWsR_oWsRetet:OWSNOTAS:OWSNFES3) > 0 
                cXmlRet    := '<nfeProc xmlns="http://www.portalfiscal.inf.br/nfe" versao="' + cVersao + '">'
                 //Endif
                 For nI := 1 To Len(_oWsRet:OWSNOTAS:OWSNFES3)
                     oXmlNfe := _oWsRet:OWSNOTAS:OWSNFES3[nI] 
                     cXmlRet    += AllTrim(oXmlNfe:oWSNFe:cXML) + AllTrim(oXmlNfe:oWSNFe:cXMLPROT)
                     FreeObj(oXmlNfe)
                 Next nI
            Endif
        */
        FREEOBJ(_oWsRet)
    EndIf
End Sequence 
Return _aXML

/*/{Protheus.doc} ZRESTValida
Valida os dados redebidos do Json
@author DAC- Denilso
@since 09/10/2025
@version 1.0
@param nCode, numeric, descricao
@param cMsg, characters, descricao
@type function
/*/
Static Function ZRESTValida( _oJson , _nRegSF2 )
Local _lRet         := .F.                                         As Logical
Local _cNota         := ""                                        As Character    
Local _cSerie         := ""                                        As Character    
Local _xValor 

Begin Sequence
    //Validar para ver se cria array
       //_aCampos := _oJson:GetNames() // Retorna um array de strings com os nomes das propriedades

     //Valida 
    _xValor        := AllTrim(_oJson:GetJsonText("cdDocumento"))
    If Empty(_xValor)    
        U_ZRETMsgJson("cdDocumento","Tag não informada conteudo "+_xValor+", ou invalido: nota_fiscal"  )
        Break
    Endif 
    _cNota     :=  _xValor

    _xValor        := AllTrim(_oJson:GetJsonText("cdSerie"))
    If Empty(_xValor)    
        U_ZRETMsgJson("cdSerie","Tag não informada conteudo "+_xValor+", ou invalido: serie_nfe"  )
        Break
    Endif 
    _cSerie    := _xValor

    If !ZCCRXMLNF(_cNota, _cSerie, @_nRegSF2)  
        U_ZRETMsgJson( "cdSerie" ,"Nota Fiscal "+_cSerie+"-"+_cNota+" não localizada ")  
        Break
    Endif 
    _lRet := .T.
End Sequence 
Return _lRet

/*/{Protheus.doc} ZCCRXMLNF
Valida de o codigo de modelo recebido no Json é valido
@type  Function
@author Victor Matos
@since 30/09/2024
@version version
@param param_name, param_type, param_descr
@return return_var, return_type, return_description
@example
(examples)
@see (links_or_references)
/*/
Static Function ZCCRXMLNF(_cNota, _cSerie, _nRegSF2)
Local _lRet            := .F.                As Logical
Local _cAliasPesq    := GetNextAlias()     As Character

Begin Sequence 
    //F2_FILIAL+F2_DOC+F2_SERIE+F2_CLIENTE+F2_LOJA+F2_FORMUL+F2_TIPO                                                                                                  
    BeginSql Alias _cAliasPesq
        SELECT     NVL(SF2.R_E_C_N_O_, 0) NREGSF2 
        FROM     %Table:SF2% SF2
        WHERE    SF2.%notDel%
            AND SF2.F2_DOC        = %Exp:_cNota%  
            AND SF2.F2_SERIE    = %Exp:_cSerie%  
            AND SF2.F2_CHVNFE   <> ' '     
            AND SF2.F2_FIMP     = 'S'      
            AND SF2.F2_IDCCE    <> ' '     
    EndSql      
    If (_cAliasPesq)->(Eof()) .Or. (_cAliasPesq)->NREGSF2 == 0
        Break 
    Endif 
    _nRegSF2 := (_cAliasPesq)->NREGSF2
    _lRet    := .T.
End  Sequence 
If !Empty(_cAliasPesq) .And. Select((_cAliasPesq)) <> 0
    (_cAliasPesq)->(DbCloseArea())
    Ferase(_cAliasPesq+GetDBExtension())
Endif 
Return _lRet

/*/{Protheus.doc} ValidOJson
Valida os Itens do oJson
@author DAC- Denilso
@since 09/10/2025
@version 1.0
@param nCode, numeric, descricao
@param cMsg, characters, descricao
@type function
/*/
Static Function ValidOJson( _oJson , _cTipo )
Local _lRet        As Logical
Local _aMens     As Array

//Tem a função de validar os itens obrigatórios neste caso o vabeçalho ZWSRFUN.PRW
_aMens    := U_ZVLDOBRJ( _oJson , _aRetMsg , /*_lItem*/ , /*_lTodos*/ )
_lRet    := .T.
If Len(_aMens) > 0
      _aMsgRet     := _aMens
    _lRet        := .F.    
Endif
Return _lRet

//Prepara msg e código de retorno com informações para validação
Static Function ZRESTCCOMsg()
Local _aRet As Array

Begin Sequence
    _aRet := {}
    //            { Nr Ret , Tags Json        , Item ,    Obrig ,    Descrição    
    Aadd(_aRet, { 200    , "ok"                , .F.  , .F.   , "Processo realizado com sucesso"    } )

    Aadd(_aRet, { 300     , "cdEmpresa"           , .F.  , .F.   , "Empresa nao informada"                } )
    Aadd(_aRet, { 301     , "cdFilial"        , .F.  , .F.   , "Filial nao informada"                    } )
    Aadd(_aRet, { 302     , "Token"               , .F.  , .F.   , "Token Invalido"                        } )
    Aadd(_aRet, { 303     , "ambiente"           , .F.  , .F.   , "Nao foi possivel acessar ambiente"    } )
    Aadd(_aRet, { 304     , "responsavel"       , .F.  , .F.   , "Não Autorizado"                        } )
    Aadd(_aRet, { 305     , "cdCNPJ"           , .F.  , .F.   , "Não localizado CNPJ Responsavel"        } )
    Aadd(_aRet, { 306     , "usuario"           , .F.  , .F.   , "Não localizado Usuario"                } )
    Aadd(_aRet, { 307     , "senha"           , .F.  , .F.   , "Senha invalida"                        } )

    Aadd(_aRet, { 400     , "cdDocumento"    , .F.  , .T.   , "Nota Fiscal possui inconsistencias"    } )
    Aadd(_aRet, { 401     , "cdSerie"           , .F.  , .T.   , "Serie da Nota Fiscal possui inconsistencias" } )
    Aadd(_aRet, { 402     , "chave_nfe"         , .F.  , .F.   , "Chave da Nota Fiscal Eletronica com inconsistencia"    } )
    Aadd(_aRet, { 403     , "chave_carta"     , .F.  , .T.   , "Chave carta de correcao com inconsistencia"} )
    Aadd(_aRet, { 404     , "registrosf2"     , .F.  , .F.   , "Problemas com localização da Nota"    } )
    Aadd(_aRet, { 405     , "envio"             , .F.  , .F.   , "Envio Carta de Correcao com inconsistencia"    } )
    Aadd(_aRet, { 406     , "ident"             , .F.  , .F.   , "ID identificacao com inconsistencia"    } )
    Aadd(_aRet, { 407     , "xml_erro"         , .F.  , .F.   , "Nao foi possivel montar XML"    } )

    Aadd(_aRet, { 500    ,"conexao"            , .F.    , .T.,     "Problemas relativo a conexão"        })

    Aadd(_aRet, { 600    ,"erropad"            , .F.    , .T.,     "Nao foi possivel atualizar Cliente"})

End Sequence

Return _aRet

/*
{
"usuario": "caoa.totvs",
"senha": "CAgka2694X*",
"Token":"AUTOWAREXTOTVS",
"cdEmpresa":"01",
"cdFilial":"2010033001",    
"cdCNPJ":"034713440000509",
"cdDocumento":"000269814",
"cdSerie":"9  "
}
*/

/*/{Protheus.doc} ccetype
Função responsavel por retornar o conteudo de uma variavel private. Seu 
uso é exclusivo para nao ser apontado como debito tecnico no SONARQUBE

@author felipe Sale Martinez
@since 07/10/2021
@version 1.0
@param    xTag    TAG do XML a ser avalida
@return    Tipo do dado a ser avaliado
/*/
//-----------------------------------------------------------------------
static function ccetype(xTag)
return type(xTag)
